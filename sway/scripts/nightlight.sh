#!/usr/bin/env bash
# Night light quick-toggle for swaync. Usage: nightlight.sh {toggle|status}
# gammastep never exits on its own under Wayland (even -x reset blocks and
# waits, since the client has to stay alive to hold the gamma adjustment),
# so it's backgrounded and tracked by pidfile instead of set-and-forget.
pidfile="${XDG_RUNTIME_DIR:-/tmp}/nightlight.pid"

running() { [[ -f "$pidfile" ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null; }

case "$1" in
    status)
        running && echo true || echo false
        ;;
    *)
        if running; then
            kill "$(cat "$pidfile")"
            rm -f "$pidfile"
            notify-send -t 2000 "Night light" "Off"
        else
            rm -f "$pidfile"
            setsid gammastep -O 4500 >/dev/null 2>&1 &
            disown
            echo $! > "$pidfile"
            notify-send -t 2000 "Night light" "On"
        fi
        ;;
esac
