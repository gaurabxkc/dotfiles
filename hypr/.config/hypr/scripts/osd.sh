#!/usr/bin/env bash
# osd.sh -- volume/mic/brightness toast, shown as a swaync notification with
# a progress bar. This is the swaync-session equivalent of the OSD quickshell
# draws for the same keys (see Osd.qml in the quickshell config).
#
# swaync renders the freedesktop "value" hint as a progress bar (see
# .notification-content progressbar in its style.css), and honours
# x-canonical-private-synchronous to replace the previous notification with
# the same tag in place -- so holding a key repeats the toast rather than
# stacking a new one on every step.
#
#   osd.sh volume up|down|mute-toggle
#   osd.sh mic mute-toggle
#   osd.sh brightness up|down

set -euo pipefail

toast() {
    # $1 tag  $2 icon  $3 value(0-100)  $4 body text
    notify-send -a OSD -t 1600 \
        -h string:x-canonical-private-synchronous:"$1" \
        -h int:value:"$3" \
        "$2  $4" 2>/dev/null || true
}

# Pick from an icon ramp by fraction, matching waybar's format-icons ramps
# for the same modules (audio.jsonc, brightness.jsonc).
ramp() {
    local frac="$1" n=$(($# - 1)) i
    shift
    i=$(awk -v f="$frac" -v n="$n" 'BEGIN{v=int(f*(n-1)+0.5); if(v<0)v=0; if(v>n-1)v=n-1; print v}')
    printf '%s\n' "${@:$((i + 1)):1}"
}

show_volume() {
    local status vol
    status=$(wpctl get-volume @DEFAULT_AUDIO_SINK@)
    if [[ "$status" == *MUTED* ]]; then
        toast volume "" 0 "Muted"
    else
        vol=$(awk '{v=int($2*100+0.5); if(v>100)v=100; print v}' <<<"$status")
        toast volume "$(ramp "$(awk -v v="$vol" 'BEGIN{print v/100}')" "" "" "")" "$vol" "${vol}%"
    fi
}

show_mic() {
    if wpctl get-volume @DEFAULT_AUDIO_SOURCE@ | grep -q MUTED; then
        toast mic "" 0 "Mic muted"
    else
        toast mic "" 100 "Mic live"
    fi
}

show_brightness() {
    local pct
    pct=$(brightnessctl -m -e4 i | awk -F, '{gsub("%","",$4); print $4}')
    toast brightness "$(ramp "$(awk -v v="$pct" 'BEGIN{print v/100}')" 󰃞 󰃟 󰃠)" "$pct" "${pct}%"
}

kind="${1:?usage: ${0##*/} volume|mic|brightness <action>}"
action="${2:-}"

case "$kind" in
volume)
    case "$action" in
    up) wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+ ;;
    down) wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- ;;
    mute-toggle) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
    *)
        echo "usage: ${0##*/} volume up|down|mute-toggle" >&2
        exit 1
        ;;
    esac
    show_volume
    ;;
mic)
    case "$action" in
    mute-toggle) wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle ;;
    *)
        echo "usage: ${0##*/} mic mute-toggle" >&2
        exit 1
        ;;
    esac
    show_mic
    ;;
brightness)
    case "$action" in
    up) brightnessctl -e4 -n2 set 5%+ >/dev/null ;;
    down) brightnessctl -e4 -n2 set 5%- >/dev/null ;;
    *)
        echo "usage: ${0##*/} brightness up|down" >&2
        exit 1
        ;;
    esac
    show_brightness
    ;;
*)
    echo "usage: ${0##*/} volume|mic|brightness <action>" >&2
    exit 1
    ;;
esac
