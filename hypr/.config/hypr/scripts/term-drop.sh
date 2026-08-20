#!/bin/sh
# Drop-down ("Quake") terminal, bound to SUPER+grave in modules/binds.lua.
#
# Ghostty's own quick terminal can only be toggled from a *focused* Ghostty
# surface: its `global:` keybind prefix is macOS-only (it parses on Linux but
# never reaches the GlobalShortcuts portal -- `hyprctl globalshortcuts` stays
# empty), and its D-Bus action list has no quick-terminal entry. So the
# drop-down is a normal Ghostty window parked on Hyprland's special:term
# workspace instead; the geometry lives in modules/windowrules.lua.
#
# Passing `title` locks it against the shell-integration title reports, which
# is what keeps the window rule matching for the life of the window.
TITLE=dropterm

running() {
	hyprctl clients -j | jq -e --arg t "$TITLE" 'any(.[]; .title == $t)' >/dev/null 2>&1
}

if ! running; then
	ghostty --title="$TITLE" >/dev/null 2>&1 &
	# Wait for it to map, so the toggle below doesn't flash an empty workspace.
	i=0
	while [ "$i" -lt 40 ] && ! running; do
		sleep 0.05
		i=$((i + 1))
	done
fi

# The Lua config plugin makes `hyprctl dispatch` evaluate its argument as Lua,
# so the plain `togglespecialworkspace term` form is a syntax error here.
hyprctl dispatch 'hl.dsp.workspace.toggle_special("term")'
