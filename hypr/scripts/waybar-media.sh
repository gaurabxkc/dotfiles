#!/usr/bin/env bash
# waybar-media.sh -- MPRIS now-playing for waybar's custom/media module.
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
# whatever class this script puts in its JSON. Polled rather than streamed with
# --follow: four cheap calls every couple of seconds, and no long-lived pipe to
# babysit.
#
# Prints one JSON object, or one empty line when nothing is playing.

set -uo pipefail

MAX=28

# JSON string escaping. Pango escaping is waybar's job -- the module sets
# "escape": true -- so this only has to produce a valid JSON string.
json_escape() {
    local s=${1//\\/\\\\}
    s=${s//\"/\\\"}
    s=${s//$'\t'/ }
    # A raw newline is invalid inside a JSON string; emit the escape sequence so
    # waybar still renders a line break in the tooltip.
    s=${s//$'\n'/\\n}
    printf '%s' "$s"
}

truncate_to() {
    local s=$1 max=$2
    if (( ${#s} > max )); then
        printf '%s…' "${s:0:max-1}"
    else
        printf '%s' "$s"
    fi
}

icon_for() {
    case "${1,,}" in
        spotify*)                    printf '' ;;
        ncspot)                      printf '' ;;
        brave*|chrom*)               printf '' ;;
        firefox*)                    printf '' ;;
        mpv|vlc)                     printf '󰕼' ;;
        *)                           printf '󰝚' ;;
    esac
}

status=$(playerctl status 2>/dev/null) || status=""
title=$(playerctl metadata title 2>/dev/null) || title=""
artist=$(playerctl metadata artist 2>/dev/null) || artist=""
player=$(playerctl metadata --format '{{playerName}}' 2>/dev/null) || player=""

# No player, no track, or a stopped husk -> empty line, module disappears.
if [[ -z $status || $status == Stopped || -z $title ]]; then
    echo
    exit 0
fi

case "$status" in
    Playing) icon=$(icon_for "$player"); class=playing ;;
    Paused)  icon="󰏤";                   class=paused  ;;
    *)       icon=$(icon_for "$player"); class=playing ;;
esac

label=$title
[[ -n $artist ]] && label="$title · $artist"
label=$(truncate_to "$label" "$MAX")

text="$icon $label"

tooltip="$title"
[[ -n $artist ]] && tooltip="$tooltip"$'\n'"$artist"
[[ -n $player ]] && tooltip="$tooltip"$'\n'$'\n'"$player"

printf '{"text":"%s","class":"%s","tooltip":"%s"}\n' \
    "$(json_escape "$text")" \
    "$class" \
    "$(json_escape "$tooltip")"
