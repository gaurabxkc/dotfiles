#!/usr/bin/env bash
# Album art for the cockpit bar's image module, masked to a circle.
#
# waybar-image(5) runs this and reads two lines: the image PATH, then the
# TOOLTIP. Printing nothing gives the module the .empty class, which the
# stylesheet collapses -- so "no art" is said by saying nothing rather than by
# pointing at a placeholder.
#
# WHY THE CIRCLE IS BAKED IN. GTK's border-radius styles a widget's background
# and border; the pixbuf a GtkImage draws is not clipped to it. A rounded #image
# is a square picture sitting in a rounded box, so the mask has to be in the
# file. It is rendered at 128px and scaled down by the module's size:20, because
# masking at thumbnail size gives a visibly stepped edge.
#
# WHAT IS CACHED is the finished PNG, not the download. Spotify serves art from
# https://i.scdn.co rather than disk, and this runs every two seconds -- so the
# steady state has to be one playerctl call and a stat, with no curl and no
# magick. Both only run on a cache miss.
#
# Player selection is -p playerctld, matching "player": "playerctld" in the
# mpris module. Not incidental: choosing a player independently would let the
# art drift out of sync with the text beside it whenever two are registered at
# once, which is the normal state here (Spotify plus a browser).
set -uo pipefail

CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/waybar-art"
PLAYER=playerctld
RENDER=128
MAX_AGE_DAYS=30

t=$'\t'

# One playerctl call for all four fields, as waybar-media.sh does, rather than
# four calls every two seconds.
line=$(playerctl -p "$PLAYER" metadata \
        --format "{{status}}${t}{{mpris:artUrl}}${t}{{artist}}${t}{{title}}" \
        2>/dev/null) || exit 0

IFS=$t read -r status url artist title <<<"$line"
: "${status:=}" "${url:=}" "${artist:=}" "${title:=}"

# Mirrors format-stopped:"" on the mpris module. A browser that stayed
# registered after playback keeps reporting an artUrl, and without this the art
# would sit on the bar beside no text at all.
case $status in
    Playing | Paused) ;;
    *) exit 0 ;;
esac

[[ -n $url ]] || exit 0

key=$(printf '%s' "$url" | sha1sum)
out="$CACHE/${key%% *}.png"

if [[ ! -s $out ]]; then
    mkdir -p "$CACHE" || exit 0
    dl=""

    case $url in
        file://*)
            # percent-decoding, because a local path arrives URL-escaped and a
            # track in a folder with a space would otherwise resolve to nothing.
            p=${url#file://}
            printf -v src '%b' "${p//%/\\x}"
            [[ -s $src ]] || exit 0
            ;;
        http://* | https://*)
            # Dot-prefixed so the *.png prune below cannot match a download in
            # flight.
            dl=$(mktemp "$CACHE/.dl.XXXXXXXX") || exit 0
            if ! curl -sfL --max-time 8 -o "$dl" "$url"; then
                rm -f "$dl"
                exit 0
            fi
            src=$dl
            ;;
        *)
            exit 0
            ;;
    esac

    # -resize ^ then -extent centre-crops to a square first, so a non-square
    # cover is cropped rather than squashed before the mask goes on.
    tmp="$out.part.$$"
    if magick "$src" \
            -resize "${RENDER}x${RENDER}^" -gravity center -extent "${RENDER}x${RENDER}" \
            \( -size "${RENDER}x${RENDER}" xc:black \
               -fill white -draw "circle $((RENDER / 2)),$((RENDER / 2)) $((RENDER / 2)),0" \
               -alpha off \) \
            -compose CopyOpacity -composite "PNG32:$tmp" 2>/dev/null; then
        # Rename rather than write in place: waybar re-reads this path every two
        # seconds and would happily render a half-written file.
        mv -f "$tmp" "$out"
    else
        rm -f "$tmp"
        [[ -n $dl ]] && rm -f "$dl"
        exit 0
    fi

    [[ -n $dl ]] && rm -f "$dl"

    # Pruned only on a MISS, so the steady state stays cheap.
    find "$CACHE" -maxdepth 1 -type f -mtime +$MAX_AGE_DAYS -delete 2>/dev/null
fi

[[ -s $out ]] || exit 0

printf '%s\n' "$out"

if [[ -n $title ]]; then
    if [[ -n $artist ]]; then
        printf '%s\n' "$title — $artist"
    else
        printf '%s\n' "$title"
    fi
fi
