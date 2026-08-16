#!/usr/bin/env bash
# screenrecord.sh -- start/stop a screen recording. Bound to swaync's 󰹑 button.
#
# Replaces the literal upstream placeholder `path/to/your/record.sh` that shipped
# in swaync/config.json, which silently did nothing when clicked.
#
# Recording is a toggle, not a one-shot: the first click starts it, the second
# stops it. wf-recorder is stopped with SIGINT rather than SIGTERM because only
# SIGINT makes it finalise the container -- SIGTERM leaves an unplayable file.
#
#   screenrecord.sh          toggle (full screen)
#   screenrecord.sh area     toggle, prompting for a region on start
#   screenrecord.sh status   print true|false -- for a swaync toggle button
#   screenrecord.sh stop     stop if running

set -uo pipefail

OUTDIR="$HOME/Videos"
PIDFILE="${XDG_RUNTIME_DIR:-/tmp}/screenrecord.pid"

is_recording() { [[ -f $PIDFILE ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; }

notify() { notify-send -t 3000 "Screen recording" "$1" 2>/dev/null || true; }

stop() {
    is_recording || { rm -f "$PIDFILE"; return 0; }
    local pid; pid=$(cat "$PIDFILE")
    kill -INT "$pid" 2>/dev/null
    # Give it a moment to write the moov atom before declaring victory.
    for _ in {1..20}; do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
    rm -f "$PIDFILE"
    notify "Saved to ${OUTDIR}"
}

start() {
    if ! command -v wf-recorder >/dev/null 2>&1; then
        notify "wf-recorder is not installed — run: sudo pacman -S wf-recorder"
        return 1
    fi

    mkdir -p "$OUTDIR"
    local out geom=()
    out="$OUTDIR/recording_$(date +%Y%m%d_%H%M%S).mp4"

    if [[ ${1-} == area ]]; then
        local region
        region=$(slurp 2>/dev/null) || { notify "Cancelled"; return 1; }
        geom=(-g "$region")
    fi

    wf-recorder "${geom[@]}" -f "$out" >/dev/null 2>&1 &
    echo $! > "$PIDFILE"
    disown
    notify "Recording… click again to stop"
}

case "${1-toggle}" in
    status)      if is_recording; then echo true; else echo false; fi ;;
    stop)        stop ;;
    area)        if is_recording; then stop; else start area; fi ;;
    toggle|"")   if is_recording; then stop; else start; fi ;;
    *)           echo "usage: ${0##*/} [toggle|area|status|stop]" >&2; exit 1 ;;
esac
