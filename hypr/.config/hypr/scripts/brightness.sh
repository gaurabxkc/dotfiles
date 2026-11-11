#!/usr/bin/env bash
# brightness.sh -- the single source of truth for the panel backlight.
#
# Every path that reads or writes brightness goes through here: the waybar icon,
# the waybar drawer bar, the XF86MonBrightness keys and the OSD toast. Before
# this script there were three of them on two incompatible scales --
# brightnessctl's -e4 curve for the keys, and a plain linear percentage for both
# waybar modules -- so at raw 922 the toast said 49% while waybar said 6% and a
# single waybar scroll moved the backlight further than four key presses did.
#
# The scale here is brightnessctl's -e4 exponential curve, which is the one that
# makes equal steps feel equal. Never mix in a linear percentage: `set 5%-`
# without -e4 subtracts 5% of MAX raw units, which near the bottom of the range
# is most of the remaining light.
#
#   brightness.sh get             -> current level, as a percentage on the curve
#   brightness.sh up | down       -> step by $STEP, clamped to [$MIN, 100]
#   brightness.sh set <pct>       -> jump to a level, same clamp
#   brightness.sh glyph           -> just the ramp icon, for osd.sh's toast
#   brightness.sh icon            -> waybar JSON for the drawer's icon module
#   brightness.sh bar             -> waybar JSON for the drawer's bar module

set -euo pipefail

STEP=5   # percentage points per notch, on the -e4 curve
MIN=10   # Floor on the -e4 curve, for the keys and the icon scroll ONLY. The
         # slider carries a higher floor of its own -- 20, set in
         # waybar/modules/brightness.jsonc -- and the two differ on purpose: a
         # key press works blind, so it is safe to let it go dimmer than you
         # could still see to aim at, whereas dragging a slider you cannot see
         # is not something you can recover from.
         #
         # 10% is raw 2 of 15360, the dimmest this panel goes while still lit,
         # and there is nothing below it worth reaching: on this curve 5% and 0%
         # both land on raw 0, i.e. backlight off, so allowing them would only
         # add a keypress that blanks the screen and another that appears to do
         # nothing on the way back up.
MAX=100
SIGNAL=7 # waybar "signal" for both brightness modules; see modules/brightness.jsonc
CELLS=10 # width of the drawer bar, in characters

bctl() { brightnessctl -m -e4 "$@"; }

get() { bctl i | awk -F, '{gsub("%","",$4); print $4+0}'; }

# Absolute sets only. brightnessctl's own delta form (`set 5%-`) cannot be given
# a floor on this curve -- its -n flag is a raw value, not a percentage, so the
# -n2 that used to guard the keys was a floor of 2/15360, i.e. black.
apply() {
    local target="$1"
    ((target < MIN)) && target=$MIN
    ((target > MAX)) && target=$MAX
    brightnessctl -q -e4 set "${target}%"
    pkill -"RTMIN+${SIGNAL}" waybar 2>/dev/null || true
    # The Quickshell bar takes the same number over IPC. Backgrounded: the call
    # costs a process start, and a brightness key must not wait on it.
    qs -c shell ipc call bar signal "$SIGNAL" >/dev/null 2>&1 &
}

# Pick from an icon ramp by percentage, over [MIN, MAX] rather than [0, 100]:
# the bottom fifth of the curve is unreachable, so spending a third of the ramp
# on it would leave the dimmest icon showing for most of the usable range.
ramp() {
    local pct="$1" n=$(($# - 1))
    shift
    awk -v p="$pct" -v lo="$MIN" -v hi="$MAX" -v n="$n" \
        'BEGIN{f=(p-lo)/(hi-lo); i=int(f*(n-1)+0.5); if(i<0)i=0; if(i>n-1)i=n-1; print i+1}' \
        | { read -r i; printf '%s\n' "${@:i:1}"; }
}

# A slider drawn in text, since waybar can only render a real GTK slider from
# its built-in backlight/slider module and that module is hardcoded to the
# linear scale -- the exact mismatch this script exists to remove.
bar() {
    local pct="$1" filled i out=""
    filled=$(awk -v p="$pct" -v lo="$MIN" -v hi="$MAX" -v c="$CELLS" \
        'BEGIN{v=int(((p-lo)/(hi-lo))*(c-1)+0.5); if(v<0)v=0; if(v>c-1)v=c-1; print v}')
    for ((i = 0; i < CELLS; i++)); do
        if ((i < filled)); then out+="━"
        elif ((i == filled)); then out+="●"
        else out+="─"
        fi
    done
    printf '%s\n' "$out"
}

case "${1:-}" in
get) get ;;
glyph) ramp "$(get)" 󰃞 󰃟 󰃠 ;;
up) apply "$(($(get) + STEP))" ;;
down) apply "$(($(get) - STEP))" ;;
set) apply "${2:?usage: ${0##*/} set <pct>}" ;;
icon)
    pct=$(get)
    printf '{"text":"%s","tooltip":"Brightness %s%%","percentage":%s}\n' \
        "$(ramp "$pct" 󰃞 󰃟 󰃠)" "$pct" "$pct"
    ;;
bar)
    pct=$(get)
    printf '{"text":"%s","tooltip":"Brightness %s%%","percentage":%s}\n' \
        "$(bar "$pct")" "$pct" "$pct"
    ;;
*)
    echo "usage: ${0##*/} get|up|down|set <pct>|glyph|icon|bar" >&2
    exit 1
    ;;
esac
