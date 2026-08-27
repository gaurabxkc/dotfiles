#!/usr/bin/env bash
# waybar-workspace.sh -- one instance per cockpit workspace pill.
#
# Why this exists instead of waybar's native hyprland/workspaces module: that
# module's icon lookup checks the workspace's own NAME first (which, for a
# normal workspace, IS its number, e.g. "3") and only falls back to state
# keys (active/empty/default) when there is no name match. So a config can
# have either every pill showing its number always -- occupied or not -- or
# no pill ever showing a specific number, with empty ones all sharing one
# generic glyph. There is no format-icons combination that shows workspace
# 3's actual "3" only while it happens to be empty. That needs real
# per-workspace conditional logic, which means a script.
#
# $1 is "1".."5" for a persistent workspace pill, or the literal "special"
# for the one pill that shows whichever scratchpad (magic/music/scratchpad/
# term) is currently toggled on screen, if any.
#
# Prints one JSON line per state change and then blocks on Hyprland's IPC
# event socket, reprinting whenever something relevant happens -- no polling,
# same shape as waybar-media.sh.

set -uo pipefail

WS=$1
SOCK="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock"

# Same window-rewrite table as modules/workspace.jsonc's two copies -- kept in
# sync by hand, same as those two already are with each other.
ICON_MAP='{
  "ghostty": "󰆍", "nvim": "󰨞", "mousepad": "󱓧", "cmake-gui": "",
  "discord": "", "vesktop": "", "spotify": "",
  "brave-browser": "󰒘", "com.anthropic.Claude": "󰫢",
  "org.localsend.localsend_app": "󰒗",
  "org.kde.kdeconnect.app": "󰦉", "org.qbittorrent.qBittorrent": "󰘿", "jd-Main": "󰇚",
  "xdg-desktop-portal-gtk": "", "nemo": "󰉖", "imv": "󰄄", "swappy": "󰄄",
  "org.gnome.FileRoller": "", "org.pwmt.zathura": "󰈦", "koodo-reader": "󰗚",
  "vlc": "󰕼", "mpv": "󰕼",
  "blueman-manager": "", "pavucontrol": "󱕂", "nm-connection-editor": "󰐻",
  "nwg-look": "󰒓", "qt5ct": "󰒓", "qt6ct": "󰒓", "kvantummanager": "󰏘",
  "designer": "󰒓", "linguist": "󰒓", "assistant": "󰒓", "pixeltool": "󰒓",
  "qdbusviewer": "󰒓"
}'
DEFAULT_ICON="󰊠"
SCRATCH_MAP='{"magic":"󱑷","music":"󰝚","scratchpad":"󰦨","term":"󰆍"}'
SCRATCH_DEFAULT="󰦨"

render_numbered() {
    local active_id wins
    active_id=$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.id // empty')
    wins=$(hyprctl clients -j 2>/dev/null) || wins='[]'
    # window-rewrite keys are matched as regexes against the class, same as
    # waybar's own window-rewrite does natively (a class like the real
    # "com.mitchellh.ghostty" only ever matches a short key like "ghostty"
    # because of that, never by exact equality).
    #
    # class is one string prefixed "ws-pill-" rather than a plain "active"/
    # "empty"/etc, and NOT also the static "class": "ws-pill" from this
    # module's own JSONC config: waybar does not appear to union a custom
    # module's static config class with the one its script returns -- found
    # by testing directly, the widget only ever carried whichever class the
    # script's JSON supplied, never both at once. So the base ws-pill look
    # (padding, min-width, colour transition) is written per state-class in
    # widget.css instead of shared through a common ".ws-pill" ancestor class.
    jq -cn --arg ws "$WS" --arg active_id "$active_id" \
        --argjson icons "$ICON_MAP" --arg def "$DEFAULT_ICON" --argjson clients "$wins" '
        ($icons | to_entries) as $entries |
        ($clients | [.[] | select(.workspace.id == ($ws|tonumber))]) as $wins |
        ($ws == $active_id) as $is_active |
        if ($wins | length) == 0 then
            {text: $ws, class: (if $is_active then "ws-pill-active" else "ws-pill-empty" end)}
        else
            {text: ([$wins[] | .class as $c |
                        (($entries | map(select(.key as $k | $c | test($k)))) [0].value // $def)]
                     | join("")),
             class: (if $is_active then "ws-pill-active" else "ws-pill-occupied" end)}
        end
    '
}

render_special() {
    local name
    name=$(hyprctl monitors -j 2>/dev/null | jq -r '[.[] | select(.focused==true)][0].specialWorkspace.name // empty')
    if [[ -z $name ]]; then
        echo '{"text": "", "class": "ws-pill-empty"}'
    else
        jq -cn --arg name "${name#special:}" --argjson icons "$SCRATCH_MAP" --arg def "$SCRATCH_DEFAULT" \
            '{text: ($icons[$name] // $def), class: "ws-pill-special"}'
    fi
}

render() {
    if [[ $WS == special ]]; then render_special; else render_numbered; fi
}

# Die when waybar does.
#
# This is a waybar custom module: waybar spawns it, reads its stdout, and is
# meant to take it down again. When waybar exits *without* reaping -- SIGKILL, a
# crash, or a plain `pkill waybar` during a theme switch -- this script used to
# be reparented to PID 1 and simply keep running. It never noticed, because it
# blocks reading socat's pipe rather than writing to the dead one: socat stayed
# attached to Hyprland's event socket, render kept firing into a pipe nobody
# reads, and nothing ever ended it.
#
# Six pills means six leaked bash plus six leaked socat per waybar restart.
# Measured 2026-08-27 after four restarts in one session: 30 orphans across three
# generations, ~300MB resident, all of it doing nothing.
#
# The parent check is folded into the read loop via `read -t`, not delegated to a
# background watchdog. A watchdog works, but it costs one extra forked bash per
# pill for the entire life of the bar -- six permanent processes to fix a leak
# that only occurs on restart, which is a worse trade than the bug. A 5s read
# timeout costs nothing: the loop is blocked in a timed wait either way, and it
# re-checks the parent every 5s at worst.
#
# socat's PID is captured through a process substitution (with `exec` inside, so
# $! is socat itself rather than a wrapping subshell) because it must be killed
# by name -- once this script exits its children are reparented and there is no
# ppid left to find them by.
WAYBAR=$PPID

exec 3< <(exec socat -U - UNIX-CONNECT:"$SOCK" 2>/dev/null)
SOCAT=$!
trap 'kill "$SOCAT" 2>/dev/null || true' EXIT

render

# `kill -0 1` fails as EPERM, so guard the PPID-1 case: run by hand rather than
# by waybar there is no parent worth watching, and the loop would exit at once.
while [[ $WAYBAR -eq 1 ]] || kill -0 "$WAYBAR" 2>/dev/null; do
    IFS= read -r -t 5 line <&3
    rc=$?
    if (( rc == 0 )); then
        case "$line" in
            workspace*|activewindow*|openwindow*|closewindow*|movewindow*| \
            createworkspace*|destroyworkspace*|activespecial*)
                render
                ;;
        esac
    elif (( rc > 128 )); then
        continue          # read timed out -- loop head re-checks the parent
    else
        break             # EOF or error: socat is gone, nothing left to read
    fi
done
