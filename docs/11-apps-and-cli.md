# 11 — Applications and CLI tools

The smaller pieces: the launcher, terminal utilities, media players, and which
application opens which file.

---

## Rofi — the launcher

`SUPER + Space`. Also does the clipboard history picker and the power menu.

`~/.config/rofi/config.rasi` is 174 lines, of which **almost everything is
commented-out reference documentation**. Only three things are live:

```rasi
configuration {
  timeout     { action: "kb-cancel"; delay: 0; }
  filebrowser { directories-first: true; sorting-method: "name"; }
}

@theme "/home/gaurab/.local/share/rofi/themes/gruvbox-material.rasi"
```

**The mode list is commented out**, meaning Rofi has no configured modes. Each
caller passes what it needs:

| Caller | Invocation |
|---|---|
| `SUPER + Space` | `rofi -show drun -show-icons` |
| `SUPER + SHIFT + Space` | `rofi -show run` |
| `SUPER + V` | `clip-picker.sh` → `rofi -dmenu -display-columns 2 -show-icons` (clipboard history, image entries thumbnailed) |
| Waybar power button | `rofi -dmenu -i -p "Power" -no-custom` |

`drun` searches desktop applications by name; `run` executes a raw command.

### ⚠ Theming

Two generated things and one you should edit:

| File | Status |
|---|---|
| `~/.local/share/rofi/themes/<slug>.rasi` | ⚠ **Fully generated** — regenerated on every switch |
| The `@theme` line in `rofi/config.rasi` | ⚠ **Generated** — `sed`-patched. The rest of the file is yours |
| `~/.config/theme/templates/rofi-<launcher>.rasi` | ★ **Edit this** — which one is active comes from `theme/launchers/<slug>.sh` |

Three layouts ship: `squared` (the "Rofi Squared / Nord" theme by Newman
Sanchez, the original), `spotlight` and `grid`. Switch with
`theme-set --launcher <slug>` or `launcher-pick` (`SUPER + CTRL + R`).
`gen_rofi()` substitutes exactly six lines into the active template — `font`,
`bg0`, `bg1`, `fg0`, `accent-color`, `urgent-color` — and passes everything
else through.

So to change the launcher's font, width or number of visible entries, edit the
template:

```rasi
font: "FiraCode Nerd Font Medium 12";
window   { width: 480; }
listview { lines: 8; columns: 1; }
```

Then `theme-set <current-theme>` to regenerate. Changes apply on Rofi's **next
launch** — it's a short-lived process, so just close and reopen it.

> `~/.local/share/rofi/themes/` also holds about twenty unrelated pre-existing
> themes (`spotlight-dark`, `windows11-*`, `rounded-*`) that `theme-set` never
> touches. The two commented `//@theme` lines above the active one are leftovers
> from that era.

---

## btop — system monitor

```sh
btop
```

Live CPU, memory, network and process view. Configured with **vim keys enabled**
(`j`/`k` to move), rounded corners, braille graphs, transparent background, and
processes sorted by memory.

| Setting | Value |
|---|---|
| `shown_boxes` | `net proc mem cpu` |
| `update_ms` | 2000 |
| `proc_sorting` | `memory` |
| `vim_keys` | true |
| `theme_background` | false — transparent, so your wallpaper shows through |

⚠ **`color_theme` is generated** by `theme-set`. Everything else in
`btop.conf` is yours — though note btop also rewrites the file itself whenever
you change a setting in its UI.

⚠ **`btop/themes/catppuccin.theme` and `rose-pine.theme` are fully generated.**
Those two palettes have no stock btop theme, so `theme-set` synthesises them.
Don't edit them; the other six themes use stock files from
`/usr/share/btop/themes/`.

btop reads its theme at startup, so a theme switch takes effect next launch.

---

## fastfetch — system info

```sh
fastfetch
```

The distro logo plus system specs. `config.jsonc` is 321 lines and hand-maintained,
**except for its colours** — `gen_fastfetch` rewrites those in place, the same
partly-generated arrangement `ghostty/config` has for its one `theme =` line.

fastfetch takes `#RRGGBB` directly since v2.42, so these are exact palette
values rather than the nearest ANSI code: `display.color.keys` → `ACCENT`,
`title` → `ACCENT2`, `output` → `FG1`, `separator` → `FG3`, the title module's
`user`/`host` → `ACCENT`/`ACCENT2`, the nine `logo.color` slots → a ramp across
the palette, and every module's `green`/`yellow`/`red` thresholds → the matching
semantic tokens.

⚠ **The threshold keys are two different things with the same name.**
`"green": "32"` is a colour; `"green": 50` is a percentage in the memory, swap
and disk modules. `gen_fastfetch`'s sed only matches a *quoted* value, which is
what keeps it from overwriting the five numeric ones with a colour.

Shows: OS, host, kernel, uptime, packages, shell, display, DE/WM, theme, icons,
font, cursor, terminal, CPU, GPU, memory, swap, disk, local IP, battery, power
adapter, locale, and a colour bar. Each row has a nerd-font icon.

Disk display hides `/efi`, `/boot` and `/boot/*`. Local IP shows IPv4 on the
default route only.

To remove a row, delete its object from the `modules` array.

---

## mpv — video player

`~/.config/mpv/mpv.conf`. Hand-maintained, and tuned for this specific laptop.

```ini
sub-font="Iosevka Nerd Font"     # matches the terminal
sub-font-size=25
sub-border-size=2
sub-shadow-offset=1

hwdec=auto-safe                  # hardware decoding where it's known safe
vo=gpu                           # deliberately NOT gpu-next
gpu-api=vulkan

scale=bilinear                   # cheap scaling
cscale=bilinear
dscale=bilinear
tone-mapping=clip                # HDR content on an SDR screen

save-position-on-quit=yes
autofit-larger=90%x90%
```

⚠ **The comment in the file is worth quoting:**

> DO NOT use `profile=gpu-hq` on a laptop. It will overheat it.

`gpu-hq` enables expensive scalers. On an i3-1215U with integrated graphics
that means sustained high temperatures. The bilinear scalers here are the
deliberate opposite choice.

`save-position-on-quit` means closing a video and reopening it resumes where you
were.

---

## zathura — PDF reader

The default PDF handler, and — with ~280 PDFs and a shelf of EPUB textbooks in
`~/Documents` and `~/Downloads` — one of the most-used apps here. Now a stow
package: `zathura/.config/zathura/{zathurarc,scripts/}`.

Vim-style keys: `j`/`k` scroll, `/` searches, `Tab` shows the index. The full
list is in [03 — Keybindings](03-keybindings.md#inside-zathura).

### The choices worth knowing

```ini
set adjust-open width          # fit-to-width; best-fit shrinks A4 body text to ~8pt
set scroll-step 80             # was 300 -- a third of a page per j
set scroll-page-aware true     # ^d / ^f stop at page boundaries
set recolor false              # dark mode OFF by default, Ctrl+R toggles
set recolor-keephue true       # ...and when on, figures stay recognisable
set recolor-reverse-video true # ...and raster images aren't inverted at all
set continuous-hist-save true  # reading position survives a hard poweroff
```

**Dark mode is no longer always-on, and that was deliberate.** Blanket `recolor`
inverts *everything*, images included — a stress-strain curve, a survey map or a
scanned handout comes out as a photo negative, which in this library is most of
what's worth looking at. `Ctrl + R` toggles it, and `keephue` +
`reverse-video` make the toggle usable: text darkens, figures don't invert.

### Two helper scripts

Bound through zathura's `exec`, which expands `$FILE` and `$PAGE`:

| Key | Script | Does |
|---|---|---|
| `Ctrl + I` | `scripts/page-to-inbox.sh` | `pdftotext -layout` the current page into a linked note in `~/Documents/Obsidian/00 Inbox/` |
| `Ctrl + G` | `scripts/ocr-region.sh` | `slurp` a region → `tesseract` → clipboard. The only way to get text out of the scanned handouts, which have no text layer |

OCR needs `tesseract-data-eng` — Arch's `tesseract` ships **no** language data,
and the copy on this machine arrived as a `libmupdf` dependency with only
Afrikaans. The script checks for `eng.traineddata` and names the package in its
error toast rather than failing silently.

### ⚠ Generated lines

**27 colour lines plus `set font`** are generated by `theme-set`'s
`gen_zathura()` step. They're marked `[gen]` in the file. Everything else —
options, keybindings, comments — is hand-maintained.

The generator is `sed` anchored to `^set <option> `, so **a generated line must
stay at column 0 in exactly that shape**. Reformat one and the `sed` matches
nothing, the step still prints a green tick, and zathura silently keeps the old
theme's colour forever. This is the failure mode to remember about this file.

Zathura reads its config at startup, so a theme switch applies on next launch.

### Version note

Checked against `zathura 2026.07.18`. `smooth-scroll`, `sandbox` and
`page-padding` — which nearly every zathurarc gist online recommends — **do not
exist** in this version and make it print `warning: Unknown option:` per line at
startup. Don't add them back. Unknown *shortcut functions* warn the same way, so
`zathura file.pdf 2>&1 >/dev/null` is the config's whole test suite.

---

## Music

Three ways to play Spotify, which is more than necessary:

| Tool | Status |
|---|---|
| **spotify-launcher** | The official client. `SUPER + S`, and what the window rule targets |
| `spotify-player` | A TUI client. **The binary is not installed** — only `~/.config/spotify-player/` and a `~/.cache/spotify-player/` with credentials survive. Themed anyway, so a reinstall lands matched |
| `ncspot` | Another TUI client. Installed (1.3.4), but its config is **0 bytes** — all defaults |

`spicetify` customises the official client: the `marketplace` and `lyrics-plus`
custom apps, plus various UI tweaks. It is **not a pacman package** — it lives at
`~/.spicetify/spicetify`, installed by hand.

> `spotify-player/app.toml` contains a `client_id` — a Spotify OAuth application
> identifier. It's public by design rather than secret, but treat the file as
> sensitive if you ever share it. Actual OAuth tokens live in
> `~/.cache/spotify-player/`, not in the config. **This is why `app.toml` is not
> a stow package** — its one theme line is edited in place, not generated.

### The official client keeps its own theme, on purpose

`theme-set` does **not** touch spicetify. The official client stays on
`current_theme = marketplace`, `color_scheme = Marketplace`, because the
Marketplace theme is the one wanted — a matching Spotify is not worth losing it.

There was a `gen_spicetify` briefly. It generated a `Themes/desk/color.ini` from
the palette and pointed `current_theme` at it, and it worked; it was removed
because switching `current_theme` away from `marketplace` is the cost, and that
trade is not worth making. Do not re-add it without deciding that again.

⚠ **The known consequence, which is unchanged and not caused by this:**
`Themes/marketplace/color.ini` is *empty* — a bare `[Marketplace]` header.
Marketplace keeps its colours in localStorage, inside Spotify's Chromium
profile. When that profile is wiped the colours go with it and the theme has to
be re-picked in the Marketplace app. That is the price of the Marketplace theme
and it is a deliberate choice.

The **TUI** client is themed, because it costs nothing — no patching, no
restart, no theme to give up:

| File | Written by |
|---|---|
| `~/.config/spotify-player/theme.toml` | `gen_spotify_player` — one `[[themes]]` palette table |

It is not in the repo, for the same reason `~/.local/share/rofi/themes/` is not:
it is rewritten wholesale on every switch. `app.toml` selects it with
`theme = "desk"` and is hand-owned.

`ncspot` is deliberately not generated: its config is empty and nothing here
uses it.

---

## Other tools

| Tool | Config | Notes |
|---|---|---|
| `htop` | `htop/htoprc` | **Self-rewriting** — htop overwrites it whenever you change a setting in its UI. Two-column layout, mouse enabled, 1.5 s refresh |
| `yazi` | `yazi/theme.toml` (+ a generated flavor) | Terminal file manager. Launch with `y` (the shell wrapper that follows its directory). Had no config at all before it was themed — see [08-shell.md](08-shell.md#the-cli-follows-the-theme-too) |
| `yay` | none | AUR helper, running on defaults |
| `thefuck` | all defaults | Every setting commented out. Aliased as `fuck` and `fk` |
| `rclone` | `rclone/rclone.conf` | One remote, `gdrive` (personal Google Drive). Mount point appears to be `~/GDRIVE` |
| `nemo` | — | The graphical file manager. `SUPER + F` |

> **`rclone.conf` contains an OAuth token.** Its permissions are correctly
> `-rw-------`, and the repo's `.gitignore` excludes it. Leave both as they are —
> don't add it to the whitelist.

---

## Default applications

`~/.config/mimeapps.list` decides what opens when you double-click a file.

| File type | Opens in |
|---|---|
| PDF | zathura |
| `.docx`, `.doc` | **Word Online** (browser) |
| `.xlsx`, `.xls` | **Excel Online** |
| `.pptx`, `.ppt` | **PowerPoint Online** |
| `discord://` links | Vesktop |
| `claude://` links | Claude Desktop |
| `claude-cli://` links | The Claude Code URL handler |

> Office used to be inconsistent: double-clicking a `.docx` opened Word Online,
> but the Waybar office icon launched `onlyoffice-desktopeditors` — which isn't
> even installed, so it did nothing. The Waybar button now opens `office.com`,
> matching `mimeapps.list`. To go the other way instead, install OnlyOffice and
> point the six office lines here at `onlyoffice-desktopeditors.desktop`.

### Changing a default

```sh
# what handles this type now?
xdg-mime query default application/pdf

# list available handlers
ls /usr/share/applications/ ~/.local/share/applications/

# set a new one
xdg-mime default org.gnome.Evince.desktop application/pdf
```

`xdg-mime default` edits `mimeapps.list` for you — usually easier than editing
it by hand.

---

## GTK and Qt appearance

Linux applications come from two toolkits and each needs telling separately.

### GTK apps (Nemo, Nautilus, most GNOME apps)

| File | Generated part | Yours |
|---|---|---|
| `gtk-3.0/settings.ini` | ⚠ `gtk-theme-name=` | icon theme (Adwaita), font (Segoe UI Variable Static Text 10), cursor, hinting |
| `gtk-4.0/settings.ini` | ⚠ `gtk-theme-name=` | same |
| `gtk-4.0/gtk.css`, `gtk-dark.css`, `assets` | ⚠ **symlinks**, created *or deleted* per theme | nothing — don't hand-create these |
| `xsettingsd/xsettingsd.conf` | ⚠ `Net/ThemeName` | icon theme, cursor, Xft |
| `~/.gtkrc-2.0` | ⚠ `gtk-theme-name=` | GTK2 apps |

GTK4 resolves themes **by file, not by name**, which is why the symlinks exist.
Themes ship different subsets, so anything the incoming theme lacks must be
*removed* — otherwise a stale link blends the previous theme in. You can see this
right now: Gruvbox-Material-Dark ships no `gtk-dark.css`, so only two of the
three links exist.

`~/.gtkrc-2.0` (for legacy GTK2 apps) is written by **both** nwg-look and
`theme-set` — it used to be nwg-look only, so GTK2 apps were stuck on whatever
theme nwg-look last set. Its own header says not to edit it; put customisations
in `~/.gtkrc-2.0.mine` instead.

### Qt apps (Kvantum-themed)

Qt theming here is **entirely indirect**, which explains why it's the weakest
link:

```
theme-set  ──writes──►  Kvantum/kvantum.kvconfig  (theme= line only)
                                  ▲
                                  │ qt5ct/qt6ct defer to Kvantum
                                  │
              qt5ct.conf:  style=kvantum
              qt6ct.conf:  style=kvantum-dark
```

`theme-set` **never touches qt5ct or qt6ct**. They're configured once to hand
control to Kvantum, and their `color_scheme_path` points at a *static*
`darker.conf`.

⚠ **Only catppuccin and gruvbox-material have real Kvantum themes.** The other
seven palettes carry `KVANTUM="__fallback__:Kv*"` and get a generic dark theme with
a warning. Nothing can be installed to fix this — no Kvantum theme exists for
them. See [06-theme-system.md](06-theme-system.md#known-limitations).

### nwg-look no longer fights the theme switcher

`nwg-look` is a GUI theme-setting tool. Its config used to have
`export-settings-ini`, `export-gtkrc-20`, `export-index-theme`,
`export-xsettingsd` and `export-gtk4-symlinks` all enabled — so running it
**rewrote exactly the files and symlinks `theme-set` owns**, silently desyncing
the desktop from `theme/state`.

All five are now `false`. nwg-look still previews themes and shows you what's
installed; `theme-set` owns the files.
→ [15-gotchas](15-gotchas-and-known-issues.md#nwg-look-silently-fought-theme-set)

### Brave — the browser chrome

Chromium has no runtime theme API and no CLI to set one. The only way in is an
extension, so `theme-set`'s `gen_brave` writes one:

```
~/.config/theme/generated/brave-theme/manifest.json
```

Manifest v3, `theme.colors` only — flat colour, no image assets, matching every
other generated surface here. `frame` takes `BG1`, the same value waybar's
`surface_container` takes, so the browser agrees with the **bar** rather than
with the wallpaper. `toolbar` is `BG2`, tab text `FG0`/`FG2`, new-tab link
`ACCENT`.

`brave-flags.conf` points at it:

```
--load-extension=/home/gaurab/.config/theme/generated/brave-theme
```

Two things about that line:

- **It must be absolute.** `/usr/bin/brave` word-splits the flags file rather
  than running it through a shell, so `~` arrives literally and the flag
  silently does nothing.
- **Brave re-reads an unpacked extension at launch**, which is the whole reload
  story — there is nothing to signal, and a theme change lands on the next
  restart. `gen_brave` says so in its `✓` line.

⚠ **Chrome 137 removed `--load-extension` — in Chrome-*branded* builds only.**
Chromium, Chrome-for-Testing and other Chromium browsers, Brave among them, were
explicitly excluded
([PSA](https://groups.google.com/a/chromium.org/g/chromium-extensions/c/1-g8EFx2BBY/m/S0ET5wPjCAAJ)).
Verified working on Brave 151. It is upstream policy, though, so if it ever
breaks the fallback is Brave's own **Appearance → Use GTK theme**, which rides
the GTK theme `gen_gtk` already sets. Zero maintenance, but only ever
approximate — GTK here is name-based, and `osaka-jade` for instance borrows
`Everforest-Green-Dark`.

`brave-flags.conf` is a stow package (`brave/`) precisely so that
`--load-extension` line survives a fresh clone. Without it `install.sh` builds a
machine where the generator runs and nothing consumes it.

---

**Next:** [12-system-layer.md](12-system-layer.md).
