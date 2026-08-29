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
# This is the ONLY nightlight implementation. sway/scripts/nightlight.sh used to
# be a second, incompatible one (pidfile + `gammastep -O`) wired to the swaync
# panel toggle, so the panel and SUPER+SHIFT+N disagreed about the current state.
# Both now call this script; `swaync` below is the state format that panel wants.
#
#   nightlight.sh           toggle (SUPER + SHIFT + N, and waybar's click action)
#   nightlight.sh status    print on|off
#   nightlight.sh swaync    print true|false -- swaync buttons-grid update-command
#   nightlight.sh waybar    same state as waybar JSON -- polled by the bar
#   nightlight.sh on|off    force a state

set -uo pipefail

TEMP=4500
# Kathmandu. Only present because gammastep requires a location; with identical
# day/night temperatures the sun position never changes the result.
LOCATION="27.7:85.3"

is_on() { pgrep -x gammastep >/dev/null; }

start() {
    # Under a lock: this is check-then-act, and three callers reach it -- the
    # SUPER bind, SwayNC's toggle button, and quickshell's Nightlight service.
    # Two of them firing together both saw "off" and both spawned a gammastep,
    # leaving two clients fighting over one gamma ramp with only one killable by
    # name. 9>&- keeps the fd out of the child, so the lock covers the decision
    # rather than the whole time the night light is on.
    exec 9>"${XDG_RUNTIME_DIR:-/tmp}/nightlight.lock"
    flock 9
    is_on && return 0
    gammastep -m wayland -l "$LOCATION" -t "$TEMP:$TEMP" -r >/dev/null 2>&1 9>&- &
    disown
    notify-send -t 2000 "Night light" "On (${TEMP}K)" 2>/dev/null || true
}

stop() {
    # Killing the resident process is the whole of "off": wlr-gamma-control
    # hands the ramp back to the compositor on disconnect. Do NOT add a
    # `gammastep -m wayland -x` reset here -- for the same reason, that
    # command can never apply-and-quit, so it hangs forever holding the
    # neutral ramp, and the stray process makes is_on() report "on" for good.
    pkill -x gammastep
    notify-send -t 2000 "Night light" "Off" 2>/dev/null || true
}

case "${1-toggle}" in
    status) if is_on; then echo on; else echo off; fi ;;
    # swaync's buttons-grid reads a bare true/false to set the .active class.
    swaync) if is_on; then echo true; else echo false; fi ;;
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
