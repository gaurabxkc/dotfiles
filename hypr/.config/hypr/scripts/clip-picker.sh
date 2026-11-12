#!/usr/bin/env bash
# clip-picker.sh -- SUPER + V clipboard history.
#
# The list itself is untouched from the original one-liner this replaces
# (cliphist list | rofi -dmenu -display-columns 2 | cliphist decode |
# wl-copy): same rows, same "[[ binary data ... ]]" placeholder text for
# images, same everything. The only addition is a preview: when the
# highlighted row is an image, its thumbnail appears in a small panel to the
# right, in a gap outside the search box -- which stays at the exact pixel
# position and size it always had. It's still one rofi window (rofi's dmenu
# mode has no hook that reports the highlighted row to an external process,
# so a second real window can't track arrow-key navigation live), just themed
# so the search box and the preview read as two separate floating pieces
# rather than one has grown wider.
#
# The trick: rofi normally centers via `location: north` with no x-offset.
# Anchoring northwest and setting x-offset to that same centered position by
# hand (computed from the monitor's logical width, below) reproduces it
# exactly, but as an anchor for a wider window -- so the left box can sit
# flush in that spot while a preview panel extends off its right edge, and
# the window's own background stays transparent so the extra space reads as
# nothing rather than as a visible blob until an image fills it.
#
# Bash strings can't hold a NUL byte -- and the icon row-option that attaches
# a thumbnail is "text\0icon\x1fpath", built out of one -- so nothing here
# ever captures a row into a variable. Everything is a temp file (raw bytes,
# NUL and all) or piped straight through, all the way into rofi's stdin.
set -uo pipefail

CACHE="$HOME/.cache/clip-picker"
mkdir -p "$CACHE"

BOX_W=660       # the original spotlight theme's width, unchanged
GAP=16
PREVIEW=300
THUMB_MAX=300   # longest edge; rofi's icon widget scales down, keeps aspect

# Reproduce rofi's own `location: north` centering math by hand, so the left
# box lands exactly where it always did. Tries Hyprland then Sway; if neither
# answers (different compositor, or a query failure), falls back to a plain,
# un-themed rofi rather than guess a position and place the box wrong.
logical_width() {
    local w s
    if command -v hyprctl >/dev/null && w=$(hyprctl monitors -j 2>/dev/null | jq -e '[.[] | select(.focused)][0] | .width / .scale' 2>/dev/null); then
        printf '%.0f\n' "$w"
        return 0
    fi
    if command -v swaymsg >/dev/null && w=$(swaymsg -t get_outputs -r 2>/dev/null | jq -e '[.[] | select(.focused)][0].rect.width' 2>/dev/null); then
        printf '%s\n' "$w"
        return 0
    fi
    return 1
}

THEME_ARGS=(-theme ~/.local/share/rofi/themes/monochrome.rasi)
if width=$(logical_width); then
    xoff=$(( (width - BOX_W) / 2 ))
    total=$(( BOX_W + GAP + PREVIEW ))
    THEME_ARGS+=(-theme-str "
window { location: northwest; x-offset: ${xoff}px; y-offset: 120px; width: ${total}px; background-color: transparent; border-radius: 0px; }
mainbox { children: [hbox]; background-color: transparent; padding: 0; }
hbox { orientation: horizontal; spacing: ${GAP}px; background-color: transparent; children: [leftbox, icon-current-entry]; }
leftbox { orientation: vertical; width: ${BOX_W}px; background-color: @bg0; border-radius: 14px; children: [inputbar, listview]; }
element { children: [element-text]; }
icon-current-entry { size: ${PREVIEW}px; }
")
fi

LIST=$(mktemp)
trap 'rm -f "$LIST"' EXIT
cliphist list > "$LIST"
[[ -s $LIST ]] || exit 0

# Drop cached thumbnails for entries cliphist no longer holds, so the cache
# doesn't grow forever.
for f in "$CACHE"/*.png; do
    [[ -e $f ]] || continue
    id=${f##*/}; id=${id%%-*}
    grep -qx "$id" <(cut -f1 "$LIST") || rm -f "$f"
done

{
    while IFS=$'\t' read -r id rest; do
        [[ -n $id ]] || continue
        if [[ $rest =~ ^\[\[\ binary\ data\ ([0-9.]+\ [A-Za-z]+)\ ([A-Za-z0-9]+)\ ([0-9]+x[0-9]+)\ \]\]$ ]]; then
            size=${BASH_REMATCH[1]} dims=${BASH_REMATCH[3]}
            # Keyed by id+dims+size, not content hash: cliphist hands out a
            # fresh id per store, so this can't go stale under an unrelated
            # image the way a bare id cache could, and a hit needs no decode.
            thumb="$CACHE/$id-$dims-${size// /}.png"
            [[ -s $thumb ]] || cliphist decode "$id" 2>/dev/null |
                magick - -auto-orient -thumbnail "${THUMB_MAX}x${THUMB_MAX}>" "png:$thumb" 2>/dev/null
            if [[ -s $thumb ]]; then
                printf '%s\t%s\x00icon\x1f%s\n' "$id" "$rest" "$thumb"
                continue
            fi
            # Thumbnailing failed (corrupt entry, missing magick) -- fall
            # through to the plain row rather than drop the entry.
        fi
        printf '%s\t%s\n' "$id" "$rest"
    done < "$LIST"
} | QS_DMENU_MODE=clip ~/.config/quickshell/bin/qs-dmenu -dmenu -i -p "Search" -display-columns 2 -show-icons "${THEME_ARGS[@]}" |
    cliphist decode | wl-copy
