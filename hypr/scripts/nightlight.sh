#!/usr/bin/env bash
# nightlight.sh -- toggle a constant warm screen tint via gammastep.
#
# binds.lua has pointed SUPER + N at this path for a while, but the file never
# existed, so the bind silently did nothing. Waybar's custom/nightlight module
# now shares it.
#
# gammastep's one-shot mode (-O) is useless under Hyprland: wlr-gamma-control
# hands the gamma ramp back to the compositor the moment the client disconnects,
# so a one-shot tint vanishes as soon as gammastep exits. Run it resident
# instead, with day and night temperatures set to the same value so it holds one
# constant temperature regardless of the sun, and treat "is the process alive"
# as the on/off state.
#
#   nightlight.sh           toggle (SUPER + N, and waybar's click action)
#   nightlight.sh status    print on|off
#   nightlight.sh waybar    same state as waybar JSON -- polled by the bar
#   nightlight.sh on|off    force a state

set -uo pipefail

TEMP=4500
# Kathmandu. Only present because gammastep requires a location; with identical
# day/night temperatures the sun position never changes the result.
LOCATION="27.7:85.3"

is_on() { pgrep -x gammastep >/dev/null; }

start() {
    is_on && return 0
    gammastep -m wayland -l "$LOCATION" -t "$TEMP:$TEMP" -r >/dev/null 2>&1 &
    disown
}

stop() {
    pkill -x gammastep
    # The compositor restores the original ramp on disconnect, but ask
    # explicitly in case another client left an adjustment behind.
    gammastep -m wayland -x >/dev/null 2>&1 || true
}

case "${1-toggle}" in
    status) if is_on; then echo on; else echo off; fi ;;
    # "alt" selects the icon from format-icons, "class" drives the CSS colour.
    waybar) if is_on; then
                printf '{"alt":"on","class":"on"}\n'
            else
                printf '{"alt":"off","class":"off"}\n'
            fi ;;
    on)     start ;;
    off)    stop ;;
    toggle) if is_on; then stop; else start; fi ;;
    *)      echo "usage: ${0##*/} [toggle|status|waybar|on|off]" >&2; exit 1 ;;
esac
