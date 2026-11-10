#!/bin/sh
# Launch, focus, or hide grbfy -- bound to SUPER+SHIFT+G in modules/binds.lua.
#
# grbfy is parked on the special:music workspace next to Spotify (see
# modules/windowrules.lua), so this is the same shape as term-drop.sh: spawn the
# window first if it is not around, so the bind never reveals an empty
# scratchpad.
#
# Pressing it repeatedly must not stack up players. Two grbfy processes fight
# over the audio device, the MPRIS bus name and the IPC socket. grbfy itself
# now refuses to start while another is running (since 2026-09-23), but that
# refusal happens inside a fresh ghostty window, which would then just show an
# error, so the guard stays here too.
#
# Three states, one key:
#   no window      -> launch it, reveal the workspace, focus it
#   window hidden  -> reveal the workspace, focus it
#   window focused -> hide the workspace again
# Revealing while Spotify happens to hold focus therefore focuses grbfy, rather
# than toggling straight back off.

set -u

CLASS='com.mitchellh.ghostty-grbfy'
BIN="$HOME/.local/bin/grbfy"
LOCK="${XDG_RUNTIME_DIR:-/tmp}/grbfy-toggle.lock"

# Serialize presses. Without this, two quick ones both see "no window" and spawn
# a player each. -n rather than blocking, so holding the key cannot queue up a
# burst of toggles that all fire once the first finishes.
if [ "${GRBFY_TOGGLE_LOCKED:-}" != 1 ] && command -v flock >/dev/null 2>&1; then
	GRBFY_TOGGLE_LOCKED=1
	export GRBFY_TOGGLE_LOCKED
	exec flock -n "$LOCK" "$0" "$@"
fi

has_window() {
	hyprctl clients -j | jq -e --arg c "$CLASS" 'any(.[]; .class == $c)' >/dev/null 2>&1
}

shown() {
	hyprctl monitors -j |
		jq -e 'any(.[]; .specialWorkspace.name == "special:music")' >/dev/null 2>&1
}

focused() {
	[ "$(hyprctl activewindow -j | jq -r '.class // ""')" = "$CLASS" ]
}

# A grbfy started from an ordinary terminal has no window of ours to show, but
# starting a second player on top of it is the thing to avoid. Say so instead of
# silently doing nothing.
#
# Asked of the process table rather than of ~/.config/grbfy/grbfy.sock.pid: that
# file is only written by the instance that wins the socket, so a grbfy that
# started while another held it runs with no PID file at all, and the stale one
# left behind names a process that is long gone. This branch is only reached
# when no grbfy window exists, so it cannot match the windowed instance.
running_elsewhere() {
	pgrep -u "$(id -u)" -x grbfy >/dev/null 2>&1
}

# The Lua config plugin evaluates `hyprctl dispatch` arguments as Lua, so the
# plain `togglespecialworkspace music` form is a syntax error here. The class
# match is a regex, so its dots are escaped -- and written as `\\.` because Lua
# collapses the pair to one backslash before Hyprland sees it.
toggle() { hyprctl dispatch 'hl.dsp.workspace.toggle_special("music")' >/dev/null; }
focus() {
	hyprctl dispatch \
		'hl.dsp.focus({ window = "class:^(com\\.mitchellh\\.ghostty-grbfy)$" })' >/dev/null
}

reveal() {
	shown || toggle
	# The special workspace animates in, and a focus issued before it has
	# settled lands on nothing -- which also breaks the next press, since it
	# would no longer see grbfy focused and so would reveal instead of hide.
	i=0
	while [ "$i" -lt 20 ]; do
		focus
		focused && return 0
		sleep 0.05
		i=$((i + 1))
	done
}

if ! has_window; then
	if running_elsewhere; then
		notify-send -a grbfy "grbfy is already running" \
			"Started outside the music workspace, so there is no window to show." \
			2>/dev/null
		exit 0
	fi
	# grbfy's window has its own font, set in ghostty/grbfy.conf. A file named
	# with --config-file loads after everything else, so it has the last word;
	# a plain --font-family flag was measured not to replace Iosevka. grbfy
	# measures the cell, so its clock and cover art stay in proportion.
	ghostty --class="$CLASS" --config-file="$HOME/.config/ghostty/grbfy.conf" -e "$BIN" >/dev/null 2>&1 &
	# Wait for it to map, so the reveal below does not flash an empty workspace.
	i=0
	while [ "$i" -lt 60 ] && ! has_window; do
		sleep 0.05
		i=$((i + 1))
	done
	reveal
	exit 0
fi

if shown && focused; then
	toggle
else
	reveal
fi
