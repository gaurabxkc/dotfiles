#!/usr/bin/env bash
# lock.sh -- lock the session, exactly once.
#
# hypridle's lock_cmd, so every lock path funnels through here: the 5-minute
# idle timeout, SUPER+ALT+L, and the lid close (before_sleep_cmd fires
# `loginctl lock-session`, which comes straight back round to lock_cmd).
#
# Usage: lock.sh            lock, or do nothing if already locked
#        lock.sh --force    kill any existing hyprlock and start a fresh one
#
# --force is for one situation only: hyprlock is alive but wedged, so the
# screen is stuck and normal invocations (correctly) refuse to touch it. Run it
# from a TTY -- Ctrl+Alt+F2, log in, `~/.config/hypr/scripts/lock.sh --force`,
# Ctrl+Alt+F1. Nothing invokes this automatically, and nothing should.

# ---------------------------------------------------------------------------
# DO NOT reintroduce a "is a lock screen actually up?" probe here.
#
# Two earlier versions of this script tried to answer that with
#
#     hyprctl layers -j | jq '... select(.namespace == "hyprlock") ...'
#
# and the answer is *always* no. hyprlock is an ext_session_lock_v1 client and
# creates no layer-shell surface at all:
#
#     $ strings /usr/bin/hyprlock | grep -c layer_shell
#     0
#     $ strings /usr/bin/hyprlock | grep -i session_lock
#     ext_session_lock_manager_v1
#     ext_session_lock_surface_v1
#     ext_session_lock_v1
#
# `hyprctl layers` lists zwlr_layer_shell_v1 surfaces. The two sets never
# intersect, and hyprctl exposes no session-lock state anywhere else (no lock
# query in --help; no lock key in `layers` or `monitors` output).
#
# So the probe reported "no lock screen" while the lock screen was right there,
# and the code behind it concluded the incumbent was wedged and kill -9'd it.
# That is not a race -- it fired every single time a second invocation showed
# up, which is every suspend, because before_sleep_cmd re-requests the lock.
#
# It destroyed the lock screen three times (2026-08-29 21:25, 2026-08-30 00:08,
# and the lid-open at 11:56 that followed). The 00:08 sequence, for the record:
# hyprlock 118789 locked fine at 23:30; the 23:35 suspend spawned a redundant
# lock.sh (121987) that froze mid-probe; on resume at 00:08:10 hyprctl started
# answering, answered "no hyprlock layer" 20 times in 5s, and 121987 killed
# 118789 and launched itself -- only to be "yeeten" by the ext_session_lock the
# corpse still held. No locker left, so Hyprland fell back to its own blank
# lock screen and the machine needed a hard power-off.
#
# If you ever need this check for real, it has to come from the session-lock
# protocol or logind, never from hyprctl layers.
# ---------------------------------------------------------------------------

# Serialise concurrent invocations.
#
# One lid close can produce two of these, milliseconds apart (logind's suspend
# path via hypridle's before_sleep_cmd, plus anything else that requests a
# lock). Two hyprlocks fighting over the single ext_session_lock_v1 is the
# "crash screen": Hyprland grants the lock to one and sends `finished` to the
# other, which aborts.
#
# fd 9 is deliberately *inherited* across the exec at the bottom, so the lock
# stays held for exactly as long as hyprlock itself lives. That makes "is a
# hyprlock already running?" an atomic question with a trustworthy answer --
# unlike anything we can ask the compositor.
exec 9>"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hyprlock.lock"

# Tablet mode (hypr/modules/touch.lua's state file, same rule as
# DeskTouch.enabled()) locks with the Quickshell lock screen instead: hyprlock
# has no on-screen keyboard and a session lock hides wvkbd, so with the
# hinge folded back the password could not be typed at all. The Quickshell
# lock (~/.config/quickshell/lock) draws its own keyboard and does
# fingerprint through pam_fprintd.
tablet_active() {
    local f="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/desk-touch.state" p o
    [ -r "$f" ] || return 1
    p=$(sed -n 2p "$f"); o=$(sed -n 3p "$f")
    case "$o" in
        on)  return 0 ;;
        off) return 1 ;;
        *)   [ "$p" = tablet ] ;;
    esac
}

qs_lock_running() { pgrep -f '^qs -c lock$' >/dev/null 2>&1; }

# Run the right locker. Not exec'd for the Quickshell one: it exits 0 after a
# real unlock, and anything else -- a QML load error, a crash while locked --
# falls through to hyprlock, which takes the session lock over. A broken
# tablet lock screen therefore costs a password prompt, never the session.
run_locker() {
    if tablet_active && command -v qs >/dev/null; then
        qs -c lock && exit 0
        echo "lock.sh: quickshell lock exited $?, falling back to hyprlock" >&2
    fi
    exec hyprlock
}

if [ "$1" = "--force" ]; then
    kill -9 "$(pidof hyprlock)" 2>/dev/null
    pkill -9 -f '^qs -c lock$' 2>/dev/null
    # Wait for the dying process to drop fd 9.
    flock -w 5 9 || {
        echo "lock.sh: --force: something still holds the lock after 5s" >&2
        exit 1
    }
    run_locker
fi

# Someone already holds it, so a hyprlock started by this script is alive.
# Nothing to do -- and in particular nothing to kill.
#
# If that hyprlock is wedged rather than healthy, this script is the wrong
# place to decide that: it cannot tell the two apart (see above), and guessing
# wrong takes down a working lock screen. Use --force by hand instead.
flock -n 9 || exit 0

# Got the lock. One last look for a hyprlock started outside this script (by
# hand, so it holds no flock and the branch above never saw it). Defer to it
# rather than starting a second one that would just get yeeten.
if pidof hyprlock >/dev/null 2>&1 || qs_lock_running; then
    exit 0
fi

# No locker running. If the compositor is still sitting in its fallback lock
# screen from a previous locker's death, this is what recovers it: a fresh
# hyprlock takes the session lock over and gives back a real password prompt.
run_locker
