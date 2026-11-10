#!/usr/bin/env bash
# page-to-inbox.sh -- send the page you are looking at into the Obsidian vault.
#
# Bound to Ctrl+I in zathurarc, which passes zathura's $FILE and $PAGE.
#
# The point is to remove the copy-paste round trip: reading a worked example in
# Hibbeler and wanting it in the notes meant selecting text by hand across a
# two-column layout, which mangles the order. pdftotext -layout gets the whole
# page in reading order in one keystroke, with a link back to the exact page so
# the note isn't orphaned from its source.
#
# Nothing here is destructive: it only ever creates a new file, and a second
# capture of the same page gets a -2, -3 suffix rather than overwriting.
#
#   page-to-inbox.sh <pdf-path> <page-number>

set -euo pipefail

file=${1:?no file passed by zathura}
page=${2:?no page passed by zathura}

INBOX="$HOME/Documents/Obsidian/00 Inbox"

notify() { command -v notify-send >/dev/null && notify-send -a zathura "$@" || true; }

command -v pdftotext >/dev/null || {
    notify "zathura" "pdftotext missing (install poppler)"; exit 1
}

# EPUB and friends go through the mupdf plugin inside zathura, but pdftotext is
# PDF-only. Fail loudly rather than writing an empty note.
[[ ${file,,} == *.pdf ]] || { notify "zathura" "Page capture only works on PDFs"; exit 1; }
[[ -r $file ]] || { notify "zathura" "Cannot read $(basename "$file")"; exit 1; }

mkdir -p "$INBOX"

title=$(basename "$file" .pdf)
# Obsidian filenames: strip the characters that break wiki-links and the
# z-library download suffixes that make half these titles 120 chars long.
slug=$(printf '%s' "$title" \
    | sed -E 's/ *\(z-library[^)]*\)//Ig; s/_compressed//Ig; s/[][#^|:\/\\*?"<>]/ /g; s/  +/ /g; s/^ +| +$//g' \
    | cut -c1-60)

dest="$INBOX/$slug - p$page.md"
n=2
while [[ -e $dest ]]; do dest="$INBOX/$slug - p$page-$n.md"; n=$((n + 1)); done

# -layout keeps columns and tables roughly where they were on the page; without
# it a two-column page interleaves line by line and is unreadable.
text=$(pdftotext -layout -f "$page" -l "$page" "$file" - 2>/dev/null || true)

# "Has a text layer" is not the same as "has text". A CamScanner export is a
# page image with the string "Scanned with CamScanner" stamped into an otherwise
# empty text layer, so a bare emptiness test passes and writes a note whose
# entire body is the watermark. Drop known watermark lines, then require enough
# words to be worth a note.
meaningful=$(printf '%s' "$text" | grep -viE 'scanned with camscanner|^[[:space:]]*$' || true)
words=$(printf '%s' "$meaningful" | wc -w)

if (( words < 5 )); then
    # A scan. Say so instead of writing a blank note, and point at the tool that
    # does work there.
    notify "zathura" "Page $page has no usable text layer -- use Ctrl+G to OCR a region"
    exit 0
fi

{
    printf -- '---\n'
    printf 'source: "%s"\n' "$file"
    printf 'page: %s\n' "$page"
    printf 'captured: %s\n' "$(date +%Y-%m-%d)"
    printf 'tags: [inbox, pdf-capture]\n'
    printf -- '---\n\n'
    printf '# %s — p%s\n\n' "$title" "$page"
    printf '> [!quote] Captured from page %s\n\n' "$page"
    printf '```\n%s\n```\n\n' "$text"
    printf -- '---\n\n## Notes\n\n\n'
} > "$dest"

notify "zathura" "Page $page → 00 Inbox/$(basename "$dest")"
