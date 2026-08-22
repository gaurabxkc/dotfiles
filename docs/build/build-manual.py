#!/usr/bin/env python3
"""Compile every doc in ~/dotfiles into one HTML manual.

Two problems this has to solve that a naive `cat *.md | cmark-gfm` does not:

  1. cmark-gfm emits no heading ids, so the ~15 cross-document anchor links
     (`06-theme-system.md#what-is-generated`) would land nowhere.
  2. Headings collide across 21 documents -- several have "## Files" -- so a
     flat slug namespace would produce duplicate ids and send links to the
     wrong chapter.

Both are fixed by namespacing every heading id with its chapter key
(`ch06--what-is-generated`) and rewriting the links to match.
"""
import html
import pathlib
import posixpath
import re
import subprocess
import sys

ROOT = pathlib.Path.home() / "dotfiles"
OUT = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path("manual.html")

# (path, chapter key, part label or None)
DOCS = [("README.md", "readme", "Overview")]
for p in sorted((ROOT / "docs").glob("*.md")):
    DOCS.append((f"docs/{p.name}", "ch" + p.name[:2], None))
DOCS.append(("system/README.md", "system", None))
# Component READMEs, linked from the main docs and otherwise dead ends in a
# single-file build.
for rel, key in [("theme/.config/theme/README.md", "rmtheme"),
                 ("waybar/.config/waybar/README.md", "rmwaybar"),
                 ("swaync/.config/swaync/README.md", "rmswaync"),
                 ("desk/.config/desk/README.md", "rmdesk")]:
    DOCS.append((rel, key, None))

CMARK = ["cmark-gfm", "--extension", "table", "--extension", "strikethrough",
         "--extension", "autolink", "--extension", "tasklist", "--unsafe"]

def slug(text):
    t = re.sub(r"<[^>]+>", "", text)
    t = html.unescape(t).lower()
    t = re.sub(r"[^\w\s-]", "", t)
    return re.sub(r"[\s_]", "-", t).strip("-") or "section"

def convert(path):
    return subprocess.run(CMARK + [str(ROOT / path)], capture_output=True,
                          text=True, check=True).stdout

# --- pass 1: convert, assign ids, collect the table of contents -------------
chapters, toc = [], []
for rel, key, part in DOCS:
    body = convert(rel)
    seen, entries = {}, []
    title_holder = []

    def add_id(m):
        level, attrs, inner = int(m.group(1)), m.group(2), m.group(3)
        s = slug(inner)
        seen[s] = seen.get(s, 0) + 1
        if seen[s] > 1:
            s = f"{s}-{seen[s]}"
        hid = f"{key}--{s}"
        if level == 1 and not title_holder:
            title_holder.append(re.sub(r"<[^>]+>", "", inner))
        elif level in (2, 3):
            entries.append((level, re.sub(r"<[^>]+>", "", inner), hid))
        return f'<h{level} id="{hid}"{attrs}>{inner}</h{level}>'

    body = re.sub(r"<h([1-6])([^>]*)>(.*?)</h\1>", add_id, body, flags=re.S)
    title = title_holder[0] if title_holder else rel
    chapters.append((key, rel, title, part, body))
    toc.append((key, title, part, entries))

# --- pass 2: rewrite cross-document links into in-page anchors --------------
# Six different files here are named README.md, so a basename lookup is
# ambiguous by construction. Links are resolved relative to the directory of the
# document that contains them, then matched on the repo-relative path.
key_by_path = {rel: key for rel, key, _ in DOCS}
# Basenames are still useful for the unambiguous NN-name.md docs.
key_by_name = {}
for rel, key, _ in DOCS:
    n = pathlib.PurePath(rel).name
    if n != "README.md":
        key_by_name[n] = key

def resolve(src_rel, target):
    """Repo-relative path for `target` as written inside `src_rel`.

    Pure string normalisation -- no filesystem access, so it works the same
    whether or not the target happens to exist.
    """
    return posixpath.normpath(posixpath.join(posixpath.dirname(src_rel), target))

def fix_links(body, key, src_rel):
    # Bare in-document anchors first: #foo -> #chNN--foo
    body = re.sub(r'href="#(?![a-z]+--)([^"]+)"', lambda m: f'href="#{key}--{m.group(1)}"', body)

    def repl(m):
        target, frag = m.group(1), m.group(2) or ""
        name = pathlib.PurePath(target).name
        resolved = resolve(src_rel, target)
        key = (key_by_path.get(target) or key_by_path.get(resolved)
               or key_by_name.get(name))
        if not key:
            return m.group(0)
        return f'href="#{key}--{frag[1:]}"' if frag else f'href="#{key}"'
    # Any relative path ending in .md. Excluding ':' keeps http(s):// URLs out,
    # and the paths here are genuinely deep -- swaync/.config/swaync/README.md,
    # ../../../desk/.config/desk/README.md -- so no fixed segment count works.
    return re.sub(r'href="([^":]+\.md)(#[^"]*)?"', repl, body)

chapters = [(k, r, t, p, fix_links(b, k, r)) for k, r, t, p, b in chapters]

# --- assemble ---------------------------------------------------------------
toc_html = ['<nav class="toc"><h2 class="toc-h">Contents</h2><ol class="toc-list">']
for key, title, part, entries in toc:
    toc_html.append(f'<li class="toc-ch"><a href="#{key}">{html.escape(title)}</a>')
    if entries:
        toc_html.append('<ul class="toc-sub">')
        for level, text, hid in entries:
            if level == 2:
                toc_html.append(f'<li><a href="#{hid}">{html.escape(text)}</a></li>')
        toc_html.append("</ul>")
    toc_html.append("</li>")
toc_html.append("</ol></nav>")

parts = []
for key, rel, title, part, body in chapters:
    parts.append(f'<article class="chapter" id="{key}">'
                 f'<p class="chapter-src">{html.escape(rel)}</p>\n{body}</article>')

OUT.write_text("\n".join(toc_html) + "\n" + "\n".join(parts), encoding="utf-8")
print(f"{len(chapters)} chapters -> {OUT}")
