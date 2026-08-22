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

# Already locked: don't stack a second hyprlock, and don't swap the image out
# from under the one that is currently up. (Was `pidof hyprlock || hyprlock`.)
pidof hyprlock >/dev/null && exit 0

# Bounded, and failure is ignored on purpose. This also runs on the path into
# suspend, where inhibit_sleep holds the machine awake until lock_cmd returns
# -- a wedged awww must never be able to delay the lock itself. Worst case the
# wallpaper simply doesn't change this time.
timeout 5 "$HOME/.config/theme/bin/wall-set" --random >/dev/null 2>&1

exec hyprlock
