#!/usr/bin/env bash
# waybar-media.sh -- MPRIS now-playing for waybar's custom/media module, with a
# dancing equaliser at the end of the label.
#
# Replaces waybar's built-in mpris module, for two reasons found while testing
# this bar:
#
#   1. A browser stays registered as an MPRIS player long after playback ends,
#      reporting Stopped with no metadata. mpris renders an empty label, waybar
#      does not hide the module on empty output, and the styled capsule paints
#      around nothing -- an empty pill parked in the bar.
#   2. mpris applies no status CSS class here, so the capsule cannot be hung off
#      .playing / .paused either. A probe rule on #mpris.stopped never matched.
#
# A custom module does hide itself when exec prints an empty line, and takes
# whatever class this script puts in its JSON.
#
# RUNS CONTINUOUSLY, not on an interval. media.jsonc sets no "interval", so
# waybar keeps this process alive and repaints on every line printed here --
# the only way to drive an animation, since the shortest interval waybar
# accepts is a whole second. The loop owns its own two clocks:
#
#   FRAME_SECS   how long one equaliser frame is held (~5.5 fps)
#   POLL_FRAMES  frames between playerctl calls, so metadata is re-read about
#                once a second no matter how fast the bars move
#
# playerctl therefore still runs at roughly the old 1-2s cadence and costs no
# more than it did before. When nothing is playing the loop drops to IDLE_SECS
# and stops animating entirely -- no player, no wakeups.
#
# Prints one JSON object per frame, or one empty line when nothing is playing.

set -uo pipefail

MAX=28
FRAME_SECS=0.18
POLL_FRAMES=6
IDLE_SECS=2

# Equaliser bars. Three columns of U+2581..U+2586, each walking its own loop of
# heights. Two rules keep it smooth and calm rather than twitchy:
#
#   1. NEVER SKIP A LEVEL. Consecutive frames -- including the wrap from the
#      last element back to the first -- differ by at most one block, so a bar
#      glides ▂▃▄▅ instead of jumping ▁▃▅▇. With only seven heights available
#      this is most of what "smooth" can mean here; frame rate barely matters
#      next to step size.
#   2. EACH BAR TRAVELS AT ITS OWN SPEED. If all three climb a level per frame
#      they spend long runs in lockstep and read as one fat block pulsing, not
#      as three bars -- the same marquee problem that the old two-level jumps
#      were dodging. BAR1 holds every height for two frames (slow, like bass),
#      BAR2 moves a level per frame, BAR3 lingers at its top and bottom. That
#      drops frames where all three agree to 4%, and with periods of 16, 10 and
#      9 the combined pattern runs 720 frames -- just over two minutes at
#      FRAME_SECS -- before it repeats.
#
# U+2587/U+2588 are left out: the tallest heights fill the line box and merge
# with their neighbours into a solid slab, and topping out at ▆ is calmer.
#
# BAR3 never descends to ▁, which makes a frame of ▁▁▁ impossible by
# construction rather than by luck. That matters because ▁▁▁ is exactly
# EQ_FLAT below, so any frame hitting it would flash the paused indicator
# mid-playback.
BAR1=(▁ ▁ ▂ ▂ ▃ ▃ ▄ ▄ ▅ ▅ ▄ ▄ ▃ ▃ ▂ ▂)
BAR2=(▃ ▄ ▅ ▆ ▅ ▄ ▃ ▂ ▁ ▂)
BAR3=(▂ ▃ ▄ ▅ ▅ ▄ ▃ ▂ ▂)

# Paused: the bars stay, flattened. Reads as "stopped moving" rather than
# "gone", and keeps the capsule the same width so the bar does not twitch on
# every play/pause.
EQ_FLAT="▁▁▁"

# Icon-to-text and text-to-equaliser gap. A plain ASCII space is too tight now
# that the bar renders in Geist: a proportional face has a far narrower space
# than the monospace Iosevka this was built against, and the icon ended up
# touching the title. U+2002 EN SPACE is half an em, so the gap holds whatever
# the text font is. waybar/modules/*.jsonc separate their icons from their
# values with the same character, written there as the JSON escape \u2002.
GAP=$'\u2002'

# The frame counter wraps here rather than growing without bound. 720 is a
# multiple of all three bar lengths and of POLL_FRAMES, so wrapping never lands
# mid-pattern or skips a poll.
CYCLE=720

# ---------------------------------------------------------------------------
# Hot path
#
# These helpers assign to a global instead of echoing, and are called bare
# rather than in $(...). A command substitution forks a subshell; the obvious
# version of this script forked six per frame -- icon, truncate, two escapes,
# the frame builder -- and measured 8% of a core at 8 fps, to animate three
# characters. Everything that does not depend on the frame counter is also
# built once per poll rather than once per frame, so a frame is now a single
# printf of an already-assembled string.
# ---------------------------------------------------------------------------

# JSON string escaping. Pango escaping is waybar's job -- the module sets
# "escape": true -- so this only has to produce a valid JSON string.
_esc=""
json_escape() {
    local s=${1//\\/\\\\}
    s=${s//\"/\\\"}
    s=${s//$'\t'/ }
    # A raw newline is invalid inside a JSON string; emit the escape sequence so
    # waybar still renders a line break in the tooltip.
    _esc=${s//$'\n'/\\n}
}

_trunc=""
truncate_to() {
    local s=$1 max=$2
    if (( ${#s} > max )); then
        _trunc="${s:0:max-1}…"
    else
        _trunc=$s
    fi
}

_icon=""
# These four were empty string literals until now -- the glyphs had been lost
# at some point before this file was first committed, so anything played
# through Spotify or a browser drew a bare leading space. Only mpv/vlc and
# the fallback still had theirs, and a paused player shows the pause glyph
# instead, which is why it stayed hidden.
icon_for() {
    case "${1,,}" in
        spotify*|ncspot)             _icon='' ;;
        cliamp|grbfy)                _icon='' ;;
        brave*|chrom*)               _icon='' ;;
        firefox*)                    _icon='' ;;
        mpv|vlc)                     _icon='󰕼' ;;
        *)                           _icon='󰝚' ;;
    esac
}

# A fractional sleep that does not fork. `read -t` is a builtin, but it needs a
# file descriptor that blocks; a FIFO opened read-write has no peer to close it
# and so never reaches EOF, and unlinking it immediately leaves nothing behind
# on disk. The fd dies with the script, so unlike a helper process there is
# nothing to orphan when waybar restarts. Falls back to sleep(1) if the FIFO
# cannot be made -- correct either way, just with the forks back.
_tick=0
if _fifo=$(mktemp -u --tmpdir "waybar-media.XXXXXXXX") && mkfifo -m 600 "$_fifo" 2>/dev/null; then
    exec 9<>"$_fifo" && _tick=1
    rm -f "$_fifo"
fi
nap() {
    if (( _tick )); then
        read -r -t "$1" -u 9 _ || :
    else
        sleep "$1"
    fi
}

# Everything playerctl knows, in one call rather than four, and only about once
# a second. Tab-delimited because a title may well contain "|" or "-" -- the
# track playing while this was written was
# "Naina ki Talwar | MC SQUARE | Hustle 2.0".
#
# Rebuilds prefix_json/tooltip_json, the parts of the output that change only
# when the track does.
status="" title="" artist="" player=""
class="" prefix_json="" tooltip_json=""
poll() {
    local line t=$'\t' label tip
    line=$(playerctl metadata \
        --format "{{status}}$t{{title}}$t{{artist}}$t{{playerName}}" \
        2>/dev/null) || line=""
    IFS=$t read -r status title artist player <<<"$line"
    : "${status:=}" "${title:=}" "${artist:=}" "${player:=}"

    # A husk of a player -- the main loop hides the module on this.
    [[ -z $status || $status == Stopped || -z $title ]] && return

    if [[ $status == Paused ]]; then
        class=paused
        _icon='󰏤'
    else
        class=playing
        icon_for "$player"
    fi

    label=$title
    [[ -n $artist ]] && label="$title · $artist"
    truncate_to "$label" "$MAX"
    json_escape "$_icon$GAP$_trunc"
    prefix_json=$_esc

    tip=$title
    [[ -n $artist ]] && tip="$tip"$'\n'"$artist"
    [[ -n $player ]] && tip="$tip"$'\n'$'\n'"$player"
    json_escape "$tip"
    tooltip_json=$_esc
}

frame=0

# Same parent check waybar-workspace.sh uses, and for the same reason. This is a
# continuous module, so waybar owns the script -- but on `pkill -9 waybar` (a
# theme switch reload, a crash) it reparents to PID 1 and spins forever, waking
# every FRAME_SECS to animate a bar nobody is reading. The FIFO trick below only
# protects the sleep helper from orphaning; nothing protected the loop itself.
#
# `kill -0 1` fails as EPERM, so the PPID-1 case is guarded: run by hand there
# is no parent worth watching and the loop would exit immediately.
WAYBAR=$PPID

while [[ $WAYBAR -eq 1 ]] || kill -0 "$WAYBAR" 2>/dev/null; do
    (( frame % POLL_FRAMES == 0 )) && poll

    # No player, no track, or a stopped husk -> empty line, module disappears.
    # Nothing to animate, so idle slowly instead of spinning at frame rate.
    if [[ -z $status || $status == Stopped || -z $title ]]; then
        echo
        frame=0
        nap "$IDLE_SECS"
        continue
    fi

    if [[ $class == paused ]]; then
        printf '{"text":"%s%s%s","class":"paused","tooltip":"%s"}\n' \
            "$prefix_json" "$GAP" "$EQ_FLAT" "$tooltip_json"
        # Frozen bars need no repaint; only the next poll matters, so wait out
        # a whole poll window in one go.
        frame=0
        nap 1
        continue
    fi

    # The only thing that changes between frames: three block characters, none
    # of which needs JSON escaping.
    printf '{"text":"%s%s%s%s%s","class":"playing","tooltip":"%s"}\n' \
        "$prefix_json" "$GAP" \
        "${BAR1[frame % ${#BAR1[@]}]}" \
        "${BAR2[frame % ${#BAR2[@]}]}" \
        "${BAR3[frame % ${#BAR3[@]}]}" \
        "$tooltip_json"

    frame=$(( (frame + 1) % CYCLE ))
    nap "$FRAME_SECS"
done
