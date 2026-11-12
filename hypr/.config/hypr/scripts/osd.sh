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
#   osd.sh power show [profile]

set -euo pipefail

toast() {
    # $1 tag  $2 icon  $3 value(0-100)  $4 body text
    #
    # Drawn by the Quickshell shell as its own pop-up (Osd/OsdWindow.qml).
    # If the shell does not answer, it goes out as a notification instead, the
    # way it always did, so a key never changes something silently.
    qs -c shell ipc call osd pop "$1" "$2" "$3" "$4" >/dev/null 2>&1 && return 0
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
        toast volume "$(printf '\U000F075F')" 0 "Muted"
    else
        vol=$(awk '{v=int($2*100+0.5); if(v>100)v=100; print v}' <<<"$status")
        toast volume "$(ramp "$(awk -v v="$vol" 'BEGIN{print v/100}')" "$(printf '\uf026')" "$(printf '\uf027')" "$(printf '\uf028')")" "$vol" "${vol}%"
    fi
}

show_mic() {
    if wpctl get-volume @DEFAULT_AUDIO_SOURCE@ | grep -q MUTED; then
        toast mic "$(printf '\uf131')" 0 "Mic muted"
    else
        toast mic "$(printf '\uf130')" 100 "Mic live"
    fi
}

# Brightness is the one reading this script does not compute itself. It defers
# to brightness.sh for both the number and the icon so the toast, the waybar
# icon and the waybar bar cannot drift apart -- they used to, badly: this toast
# said 49% while waybar said 6% for the same backlight, because the two were
# reading the same raw value through different percentage curves.
brightness=${0%/*}/brightness.sh

show_brightness() {
    local pct
    pct=$("$brightness" get)
    toast brightness "$("$brightness" glyph)" "$pct" "${pct}%"
}

# The power profile is the one reading here that no keybind produces, and
# cannot be made to. Fn+Q on this laptop never reaches the compositor: the EC
# handles it in firmware, cycling /sys/firmware/acpi/platform_profile itself
# without emitting a keycode -- eleven presses watched across every input
# device produced not one event. So there is no `hl.bind` to hang this on, and
# the toast is fired by power-osd.service instead, which watches the *result*.
#
# That is also why this takes the profile as an argument: the watcher has
# already read the new value off the sysfs attribute that woke it, and asking
# for it again here would race the next press -- ppd in particular is up to two
# seconds behind the key. The no-argument form is for calling it by hand.
#
# The bar is a three-stop ladder rather than a percentage. The profiles are
# ordered but not measurable, and dropping the value would make this the only
# toast in the set that swaync draws without one.
show_power() {
    local prof="${1:-}" icon label value
    [[ -n $prof ]] || prof=$(powerprofilesctl get 2>/dev/null) || true
    # Two spellings for three profiles, because the two sources name them
    # differently: the kernel's platform_profile says low-power, ppd calls the
    # same thing power-saver. Both are accepted so the toast does not depend on
    # which one the caller read.
    case "$prof" in
    low-power | power-saver) icon=$(printf '\U000F032A') label="Power saver" value=33 ;;
    balanced) icon=$(printf '\U000F05D1') label="Balanced" value=66 ;;
    performance) icon=$(printf '\U000F04C5') label="Performance" value=100 ;;
    # An unreadable profile, or a name this ramp predates. Still toasted: a
    # silent no-op here would look exactly like the key not working.
    *) icon=$(printf '\U000F04C5') label="Profile ${prof:-unknown}" value=0 ;;
    esac
    toast power "$icon" "$value" "$label"
}

kind="${1:?usage: ${0##*/} volume|mic|brightness|power <action>}"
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
    # Not brightnessctl directly: its -n floor is a raw value, so the -n2 this
    # used to pass was a floor of 2/15360, i.e. a black screen. brightness.sh
    # clamps on the percentage curve instead, and signals waybar.
    up) "$brightness" up ;;
    down) "$brightness" down ;;
    *)
        echo "usage: ${0##*/} brightness up|down" >&2
        exit 1
        ;;
    esac
    show_brightness
    ;;
power)
    case "$action" in
    show) show_power "${3:-}" ;;
    *)
        echo "usage: ${0##*/} power show [profile]" >&2
        exit 1
        ;;
    esac
    ;;
*)
    echo "usage: ${0##*/} volume|mic|brightness|power <action>" >&2
    exit 1
    ;;
esac
