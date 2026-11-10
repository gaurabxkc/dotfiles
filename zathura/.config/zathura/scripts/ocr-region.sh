#!/usr/bin/env bash
# ocr-region.sh -- drag a box, get its text on the clipboard.
#
# Bound to Ctrl+G ("grab") in zathurarc.
#
# This exists for the scanned material -- CamScanner exports, the photographed
# geology and survey handouts. Those PDFs are images of pages, so they have no
# text layer: `/` finds nothing, text selection selects nothing, and
# page-to-inbox.sh correctly refuses. Screenshotting the region and running it
# through tesseract is the only way to get the words out.
#
# Screen-space, not document-space: it captures what is on screen, so zoom in
# before grabbing. OCR accuracy tracks the pixel height of the glyphs, and a
# page fitted to the window is usually too small to read reliably.

set -euo pipefail

notify() { command -v notify-send >/dev/null && notify-send -a zathura "$@" || true; }

for dep in grim slurp tesseract wl-copy; do
    command -v "$dep" >/dev/null || { notify "zathura" "OCR needs $dep"; exit 1; }
done

# tesseract on Arch ships NO language data of its own -- each language is a
# separate package, and the copy pulled in here as a libmupdf dependency
# arrived with only Afrikaans and orientation-detection. Without this check the
# failure is a bare "Tesseract couldn't load any languages" on a stderr nobody
# sees, and Ctrl+G just appears to do nothing.
LANG_DATA=${TESSDATA_PREFIX:-/usr/share/tessdata}
[[ -r "$LANG_DATA/eng.traineddata" ]] || {
    notify -u critical "zathura" "OCR needs English data: sudo pacman -S tesseract-data-eng"
    exit 1
}

# slurp exits non-zero when cancelled with Escape -- that is a normal way to
# back out, not an error worth a toast.
geom=$(slurp 2>/dev/null) || exit 0
[[ -n $geom ]] || exit 0

tmp=$(mktemp --suffix=.png)
trap 'rm -f "$tmp"' EXIT

grim -g "$geom" "$tmp" || { notify "zathura" "Screen capture failed"; exit 1; }

# --dpi 300 tells tesseract the glyphs are print-sized; without it, it guesses
# from the (screen-resolution) PNG and warns, and quality drops on small text.
text=$(tesseract "$tmp" - --dpi 300 -l eng 2>/dev/null || true)

if [[ -z ${text//[[:space:]]/} ]]; then
    notify "zathura" "OCR found no text — try zooming in first"
    exit 0
fi

printf '%s' "$text" | wl-copy
notify "zathura" "OCR → clipboard ($(printf '%s' "$text" | wc -w) words)"
