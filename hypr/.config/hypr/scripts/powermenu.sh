#!/usr/bin/env bash
# powermenu.sh -- session actions in a rofi menu.
#
# wlogout is not installed, and rofi is already the picker everywhere else in
# this setup (SUPER + Space launcher, the cliphist picker), so this reuses rofi
# via -dmenu rather than adding another dependency. Waybar's custom/power
# module calls it.

set -uo pipefail

# The right-hand column is the keybind that does the same thing without opening
# the menu -- read from binds.lua by lib/menu.sh, so it cannot drift.
. "$HOME/.config/desk/lib/menu.sh"

options="$(
    entry "󰌾" "Lock" "loginctl lock-session"
    entry "󰍃" "Log out"
    entry "󰤄" "Suspend"
    entry "󰜉" "Reboot"
    entry "󰐥" "Shut down"
)"

# -no-custom: only the five entries are selectable, so a stray Enter on typed
# text can't fall through to the case below unmatched.
choice=$(printf '%s\n' "$options" | ~/.config/quickshell/bin/qs-dmenu -dmenu -i -p "Power" -no-custom) || exit 0

case "$choice" in
    # loginctl, not hyprlock: see the note on the lock bind in modules/binds.lua
    *Lock*)        exec loginctl lock-session ;;
    *"Log out"*)   exec hyprctl dispatch exit ;;
    *Suspend*)     exec systemctl suspend ;;
    *Reboot*)      exec systemctl reboot ;;
    *"Shut down"*) exec systemctl poweroff ;;
esac
