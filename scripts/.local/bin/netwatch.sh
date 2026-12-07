#!/usr/bin/env bash
# Logs only state CHANGES so the next outage is pinpointed without noise.
LOG="${NETWATCH_LOG:-$HOME/.local/state/netwatch.log}"
# WAN counts as up if ANY of these answers; one host dropping ICMP is not an outage
HOSTS="${NETWATCH_HOSTS:-1.1.1.1 8.8.8.8 9.9.9.9}"
last=""
nid=""      # notification id, reused so alerts replace each other instead of stacking
drops=()    # epoch of each confirmed drop, for the "N drops" flap count

probe() {
    gw=$(ip route | awk '/default/{print $3; exit}')
    ssid=$(nmcli -t -f NAME connection show --active 2>/dev/null | head -1)

    if [ -z "$gw" ]; then
        state="NO_GATEWAY(no wifi assoc)"
    elif ping -c3 -W2 -i 0.3 "$gw" >/dev/null 2>&1; then
        state="WAN_DOWN(router alive, no internet -> ISP/PPPoE side)"
        for h in $HOSTS; do
            if ping -c3 -W2 -i 0.3 "$h" >/dev/null 2>&1; then
                state="OK"
                break
            fi
        done
    else
        # router not answering: is it even on the air?
        if nmcli -t -f SSID dev wifi 2>/dev/null | grep -qxF "$ssid"; then
            state="ROUTER_HUNG(SSID present, gateway silent)"
        else
            state="ROUTER_GONE(SSID off air -> reboot/crash)"
        fi
    fi
}

notify() {  # urgency, title, body
    nid=$(notify-send -p ${nid:+-r "$nid"} -u "$1" "$2" "$3" 2>/dev/null) || nid=""
}

while :; do
    probe
    # a new bad reading must survive a second look before it counts;
    # a single missed burst of pings is a blip, not an outage
    if [ "$state" != "OK" ] && [ "$state|$ssid|$gw" != "$last" ]; then
        sleep 3
        probe
    fi

    key="$state|$ssid|$gw"
    if [ "$key" != "$last" ]; then
        printf '%s  ssid=%-22s gw=%-15s %s\n' \
            "$(date '+%Y-%m-%d %H:%M:%S')" "${ssid:--}" "${gw:--}" "$state" >> "$LOG"
        # shout on the way down, so a mid-download outage is not silent
        case "$state" in
            ROUTER_GONE*|ROUTER_HUNG*|WAN_DOWN*)
                now=$(date +%s)
                recent=("$now")
                for t in "${drops[@]}"; do
                    [ $((now - t)) -lt 600 ] && recent+=("$t")
                done
                drops=("${recent[@]}")
                body="$state"
                [ "${#drops[@]}" -gt 1 ] && body="$body
${#drops[@]} drops in the last 10 min"
                notify critical "Network: ${state%%(*}" "$body" ;;
            OK) [ -n "$last" ] && [ "${last%%|*}" != "OK" ] && \
                notify normal "Network recovered" "was: ${last%%|*}" ;;
        esac
        last="$key"
    fi
    sleep 10
done
