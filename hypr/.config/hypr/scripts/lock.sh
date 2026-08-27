#!/usr/bin/env bash
# lock.sh -- re-roll the wallpaper, then lock.
#
# hypridle's lock_cmd, so every lock path funnels through here: the 5-minute
# idle timeout, SUPER+SHIFT+L, and the lid close (before_sleep_cmd fires
# `loginctl lock-session`, which comes straight back round to lock_cmd).
# Rolling the wallpaper here means the lock screen you open the lid to -- and
# the desktop revealed behind it -- are a different image every time.
#
# Order matters: wall-set rewrites `$wall` in hyprlock's layout with sed, and
# hyprlock reads its config only at startup, so the roll has to complete
# *before* hyprlock launches. Nothing after the fact can repaint it.

# Serialise concurrent invocations.
#
# One lid close used to produce two of these, milliseconds apart (logind's
# suspend path via hypridle's before_sleep_cmd, plus a switch:on:Lid Switch
# bind). The old guard was check-then-act with a multi-second wallpaper roll in
# the middle, so both passed it before either had exec'd, and two hyprlocks
# then fought over the single ext_session_lock_v1. The loser aborts -- that is
# the "crash screen". The duplicate trigger is gone now, but the race is a
# property of this script, so close it here too.
#
# fd 9 is deliberately *inherited* across the exec at the bottom: the lock then
# stays held for as long as hyprlock itself lives, so a later invocation can
# tell "a lock is already up" atomically rather than guessing from pidof.
exec 9>"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hyprlock.lock"

# A real, live hyprlock always owns a layer in the "hyprlock" namespace.
# A bare pidof match isn't enough: hyprlock can survive as a process (GPU reset
# on resume, crash, orphaned when hypridle exits -- reparented to PID 1)
# without holding a layer-shell surface, which leaves the screen genuinely
# unlocked while a pidof check still thinks it's covered.
hyprlock_has_surface() {
    hyprctl layers -j 2>/dev/null |
        jq -e '[.[].levels[][] | select(.namespace == "hyprlock")] | length > 0' >/dev/null
}

if ! flock -n 9; then
    # Lost the race -- someone else owns the lock session.
    #
    # Do NOT conclude "no surface yet, must be stale" here. The winner is
    # typically still in the few hundred ms before hyprlock maps its surface,
    # and killing it then would destroy the very lock we just lost to and drop
    # the session onto Hyprland's blank fallback -- the crash screen again.
    # Give it a real grace period, and only act if it never appears.
    for _ in $(seq 1 20); do
        hyprlock_has_surface && exit 0
        sleep 0.25
    done

    # 5s and still no surface: genuinely wedged. Reclaim it.
    kill -9 $(pidof hyprlock) 2>/dev/null
    flock -w 5 9 || exit 0
fi

# Got the flock. One last check for a hyprlock started outside this script (by
# hand, so it holds no flock and the branch above never saw it).
if pid=$(pidof hyprlock); then
    hyprlock_has_surface && exit 0
    kill -9 $pid 2>/dev/null
fi

# Bounded, and failure is ignored on purpose. This also runs on the path into
# suspend, where inhibit_sleep holds the machine awake until the session is
# locked -- a wedged awww must never be able to delay the lock itself, or it
# delays the suspend with it. Worst case the wallpaper just doesn't change.
timeout 5 "$HOME/.config/theme/bin/wall-set" --random >/dev/null 2>&1

exec hyprlock
