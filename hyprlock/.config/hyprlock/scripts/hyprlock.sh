#!/usr/bin/env bash
#
# UNREACHABLE, and kept deliberately -- see docs/15, "Inert-but-kept files".
#
# ⚠ If you ever wire this up, do not leave it as it is. It calls `hyprlock`
# directly, which walks past the single lock owner: hypr/scripts/lock.sh holds
# an flock for as long as hyprlock lives, and two lockers fighting over the one
# ext_session_lock_v1 is the crash screen. It also skips hypridle's
# on_lock_cmd, so the mic stays live while locked.
#
# Route it through `loginctl lock-session` like every other lock trigger, and
# make the music layout the one lock.sh starts.

if [[ "$(playerctl -p spotify status 2>/dev/null)" == "Playing" ]]; then
    pkill glava

    # Start Glava (NOT desktop mode)
    glava &
    sleep 0.6

    # Focus Glava window
    hyprctl dispatch focuswindow class:glava
    sleep 0.1

    # Fullscreen focused window
    hyprctl dispatch fullscreen 

    # Lock screen
    hyprlock --config ~/.config/hyprlock/music.conf
else
    hyprlock
fi

pkill glava
