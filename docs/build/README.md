# docs/build — turning the docs into PDFs

Two documents come out of here. Neither is committed as a PDF: they are
generated, and a 7 MB binary that goes stale the moment a doc changes does not
belong in git.

```sh
./docs/build/build-manual.sh      ~/Dotfiles-System-Manual.pdf   # all 25 docs, ~159pp
./docs/build/build-field-guide.sh docs/build/field-guide.html \
                                  ~/Dotfiles-Field-Guide.pdf     # the 9pp overview
```

Requires `cmark-gfm` and `brave` (any Chromium works — it is the rendering
engine, not the browser, that matters). Fonts come from Google Fonts over the
network and are embedded in the output, so the PDFs render identically on a
machine that has none of them installed.

---

## Why it is not just `cat *.md | cmark-gfm`

`build-manual.py` exists to solve two things that a naive concatenation gets
wrong, both of which produce a document that *looks* fine and is quietly broken:

**1. cmark-gfm emits no heading ids.** About fifteen cross-document links point
at anchors (`06-theme-system.md#what-is-generated`). Without generated ids they
all land nowhere.

**2. Heading slugs collide across 25 documents.** Several docs have a `## Files`
or a `## Styling`. In one merged file a flat slug namespace means duplicate ids,
and every link to the second one silently jumps to the first.

Both are fixed by namespacing every id with its chapter key —
`ch06--what-is-generated` — and rewriting links to match. The slug algorithm
mirrors GitHub's, including the detail that it emits **one hyphen per space**
rather than collapsing runs, so a heading containing an em dash produces a
double hyphen exactly as it does on GitHub.

Link rewriting resolves relative paths against the directory of the document
that contains them, because six different files here are named `README.md` and a
basename lookup cannot tell them apart.

The build verifies itself — it is worth re-running these after adding a doc:

```sh
python3 docs/build/build-manual.py /tmp/body.html
python3 - <<'EOF'
import re, pathlib
s = pathlib.Path('/tmp/body.html').read_text()
ids  = set(re.findall(r'id="([^"]+)"', s))
refs = set(re.findall(r'href="#([^"]+)"', s))
print('broken anchors:', len(refs - ids))
print('unrewritten .md links:', len(re.findall(r'href="[^"#]*\.md[^"]*"', s)))
EOF
```

Both numbers should be `0`. That check found a real broken link in
`desk/.config/desk/README.md`, which pointed at `../theme/README.md` — correct
in the *stowed* layout, where both land in `~/.config/`, but broken in the repo
and on GitHub.

---

## Print notes

Paper is not dark mode, so both builds force the light palette. The field guide
additionally tightens its flow diagrams: they scroll horizontally on screen, and
paper has no scrolling, so an untightened six-node chain wrapped and stranded
its last node under an arrow pointing at nothing.

There are no page numbers. Chrome's headless `--print-to-pdf` can only produce
its own header/footer, which includes the `file:///tmp/…` source path, and CSS
`@page` margin boxes are not implemented. The table of contents is clickable
instead — the manual carries 691 link annotations and 333 named destinations.
