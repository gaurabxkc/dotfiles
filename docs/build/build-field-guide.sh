#!/usr/bin/env bash
# build-pdf.sh -- render field-guide.html to a print-ready PDF.
#
# The artifact HTML is a fragment: the Artifact host wraps it in
# <!doctype html><head></head><body> at publish time. For a standalone render
# we have to supply that wrapper ourselves, plus print-only rules:
#
#   * data-theme="light" -- paper is not dark mode.
#   * .chain wraps       -- the flow diagrams scroll horizontally on screen
#                           (overflow-x:auto); on paper there is no scrolling,
#                           so an unwrapped chain would simply be guillotined
#                           at the page edge.
#   * break-inside rules -- keep a why-box, a card or a diagram from splitting
#                           across a page boundary mid-thought.
set -euo pipefail
SRC="${1:?usage: build-pdf.sh <source.html> <out.pdf>}"
OUT="${2:?usage: build-pdf.sh <source.html> <out.pdf>}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

{
  printf '%s\n' '<!doctype html>' '<html lang="en" data-theme="light">' '<head>'
  printf '%s\n' '<meta charset="utf-8">'
  printf '%s\n' '<meta name="viewport" content="width=device-width,initial-scale=1">'
  cat "$SRC"
  cat <<'CSS'
<style>
@page { size: A4; margin: 15mm 14mm 16mm; }
html, body { background:#fff !important; }
body { padding:0 !important; font-size:10.2pt; line-height:1.5; }
.wrap { max-width:none; }
.col { max-width:none; }

/* Chains scroll sideways on screen; on paper they must wrap instead. */
.flow { overflow:visible !important; page-break-inside:avoid; break-inside:avoid; }
.chain { flex-wrap:wrap; gap:6px 0; min-width:0; }
/* The lock-path chain is six nodes wide -- ~800px against ~690px of A4 content
   width, so it wrapped and stranded the final node under the trigger column
   with an arrow pointing at nothing. Tighten nodes and arrows until it fits on
   one line rather than letting it wrap into nonsense. */
.node { white-space:nowrap; font-size:7.4pt; padding:7px 9px; gap:2px; }
.node span { font-size:6.6pt; }
.arw  { padding:0 5px; font-size:10px; }
.fan  { gap:4px; }
.flow { padding:16px; }

pre { white-space:pre-wrap; word-break:break-word; font-size:8.6pt;
      page-break-inside:avoid; break-inside:avoid; }
table { min-width:0; font-size:9.2pt; }
.tw { overflow:visible !important; }

.why, .card, .ba, .machine, .files { page-break-inside:avoid; break-inside:avoid; }
h1, h2, h3 { page-break-after:avoid; break-after:avoid; }
section { page-break-inside:auto; padding:26px 0; }
.mast { padding:0 0 26px; }
h1 { font-size:30pt; }
h2 { font-size:16pt; }
h3 { font-size:11.5pt; }
.cheat { grid-template-columns:1fr 1fr; }
tr, li { page-break-inside:avoid; break-inside:avoid; }
footer { padding-top:24px; }
</style>
CSS
  printf '%s\n' '</head><body>' '</body></html>'
} > "$TMP/print.html"

# Fonts come from Google Fonts over the network; give them time to land before
# the snapshot, or the PDF silently falls back to the generic stacks.
brave --headless --disable-gpu --no-sandbox \
      --virtual-time-budget=12000 \
      --no-pdf-header-footer \
      --print-to-pdf="$OUT" \
      "file://$TMP/print.html" 2>/dev/null

[[ -s $OUT ]] || { echo "build-pdf: no output produced" >&2; exit 1; }
echo "wrote $OUT ($(du -h "$OUT" | cut -f1))"
