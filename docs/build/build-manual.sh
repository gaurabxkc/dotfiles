#!/usr/bin/env bash
# Assemble title page + CSS + compiled body, then render to PDF.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="${1:?usage: build-manual.sh <out.pdf>}"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

python3 "$HERE/build-manual.py" "$TMP/manual-body.html" >&2

NDOCS=$(grep -c 'class="chapter"' "$TMP/manual-body.html")
NLINES=$(cd "$HOME/dotfiles" && cat README.md docs/*.md system/README.md \
         theme/.config/theme/README.md waybar/.config/waybar/README.md \
         swaync/.config/swaync/README.md desk/.config/desk/README.md | wc -l)
COMMIT=$(cd "$HOME/dotfiles" && git rev-parse --short HEAD)

{
  printf '%s\n' '<!doctype html>' '<html lang="en" data-theme="light">' '<head>' '<meta charset="utf-8">'
  printf '%s\n' '<title>Dotfiles System Manual</title>'
  printf '%s\n' '<link rel="preconnect" href="https://fonts.googleapis.com">'
  printf '%s\n' '<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>'
  printf '%s\n' '<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Archivo:wght@600;700&family=IBM+Plex+Sans:wght@400;500;600&family=JetBrains+Mono:wght@400;500;700&display=swap">'
  cat "$HERE/manual.css"
  printf '%s\n' '</head><body>'
  cat <<HTML
<section class="titlepage">
  <p class="eyebrow">Arch Linux &middot; Hyprland</p>
  <h1>Dotfiles<br>System Manual</h1>
  <p class="sub">The complete documentation for one hand-built Linux laptop &mdash; every configuration file, why it is the way it is, and how to change it.</p>
  <div class="meta">
    <b>${NDOCS}</b> documents &middot; <b>${NLINES}</b> lines of source<br>
    Lenovo 82R7 &middot; Intel Core i3-1215U &middot; 7.3&nbsp;GiB &middot; Intel UHD<br>
    Hyprland &middot; Waybar &middot; SwayNC &middot; Rofi &middot; Ghostty &middot; zsh<br>
    Generated $(date '+%-d %B %Y') from <b>~/dotfiles</b> @ ${COMMIT}
  </div>
</section>
HTML
  cat "$TMP/manual-body.html"
  printf '%s\n' '</body></html>'
} > "$TMP/manual.html"

brave --headless --disable-gpu --no-sandbox \
      --virtual-time-budget=30000 \
      --no-pdf-header-footer \
      --print-to-pdf="$OUT" \
      "file://$TMP/manual.html" 2>/dev/null

[[ -s $OUT ]] || { echo "render-manual: no output" >&2; exit 1; }
echo "wrote $OUT ($(du -h "$OUT" | cut -f1))"
