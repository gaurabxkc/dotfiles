# 06 — The theme system

One command repaints the entire desktop. Eight themes, and every one of them
recolours Waybar, Hyprland, the lock screen, notifications, Rofi, btop, Ghostty,
WezTerm, GTK apps, Qt apps, the shell prompt and Neovim — from a single 14-line
palette file.

**This is the most important chapter in these docs**, because it's the reason
some config files must never be edited by hand.

There is an excellent `theme/README.md` in that directory — read it for the
design rationale and the hard-won implementation notes. This chapter covers what
it omits: the wallpaper tools, and the complete generated-file table.

---

## Using it

```sh
theme-set                  # print the current theme
theme-set --list           # list all eight, current one starred
theme-set kanagawa         # switch
theme-set kanagawa         # re-run: same colours, new random wallpaper

theme-pick                 # visual picker — SUPER + W
wall-pick                  # wallpaper picker for the current theme — SUPER + SHIFT + W
wall-set --random          # new wallpaper, same colours
wall-set --list            # what's available
wall-audit                 # check wallpapers aren't too bright

theme-fetch-wallpapers     # one-time download; --force to re-fetch
```

The eight themes:

`catppuccin` · `dracula` · `everforest` · `gruvbox-material` · `kanagawa` ·
`nord` · `rose-pine` · `tokyo-night`

A wallpaper is picked at random from the theme's folder on **every run**,
including re-applying the same theme — so switching back and forth doesn't give
you an identical desktop.

---

## How it works

```
   theme/palettes/kanagawa.sh          ← THE source of truth. 19 colours.
              │
              │  sourced by
              ▼
   theme/bin/theme-set  ───────────────────────────────┐
              │                                        │
    ┌─────────┼─────────┬──────────┬─────────┐         │
    ▼         ▼         ▼          ▼         ▼         ▼
  waybar    hypr     hyprlock    rofi      btop     ghostty
  colors    colors   layout      theme     theme    theme
  .css      .lua     .conf       .rasi     .theme   line
    │
    └──► swaync imports waybar's colors.css automatically
                                                     … + wezterm, starship,
                                                       GTK, xsettingsd,
                                                       Kvantum, nvim
              │
              ▼
        awww img <wallpaper>      ← desktop AND lock screen get the same image
              │
              ▼
        hyprctl reload · killall -SIGUSR2 waybar · swaync-client --reload-css
```

### The font profile

Colours are one axis; families and sizes are the other. `theme/fonts/<slug>.sh`
holds the second, and `theme-set` sources it alongside the palette on every run.

```sh
NAME="Iosevka"
MONO="Iosevka Nerd Font"; MONO_STYLE="SemiBold"
MONO_PROPO="Iosevka Nerd Font Propo"   # waybar's block-glyph tier
UI="Geist"                             # waybar proportional tier
UI_GTK="Segoe UI Variable Static Text"
ROFI="Iosevka Nerd Font"; ROFI_STYLE="Medium"
SIZE_TERM=14; SIZE_BAR=10; SIZE_GTK=10; SIZE_ROFI=12
```

```sh
theme-set --list-fonts            # iosevka, jetbrains, plain
theme-set --font jetbrains        # implies --keep-wallpaper
desk-font                         # the rofi picker  (SUPER + ALT + W)
```

Font names are checked with `fc-list` before anything is written. Fontconfig
**substitutes** a missing family instead of failing, so an unchecked name
renders as something else with no error anywhere — which is precisely what had
been happening, undetected, with the rofi template's `FiraCode Nerd Font`
(not installed here; it was resolving to Noto Sans). A family that is missing
now warns and leaves the previous, working font in place.

Anything that rewrites `theme/state` must carry every key through — it is a
full rewrite, not a patch, so an un-emitted key is dropped. `wall-set` had to be
taught about `FONT=` for this reason.

### The palette

`theme/palettes/kanagawa.sh` — the entire file:

```sh
NAME="Kanagawa"
BG0=16161d; BG1=1f1f28; BG2=2a2a37; BG3=363646
FG0=dcd7ba; FG1=c8c093; FG2=727169; FG3=54546d
ACCENT=957fb8; ACCENT2=7fb4ca
RED=c34043; ORANGE=ffa066; YELLOW=c0a36e; GREEN=76946a
CYAN=6a9589; BLUE=7fb4ca; MAGENTA=d27e99
BORDER_ACTIVE=957fb8; BORDER_INACTIVE=727169
GHOSTTY="Kanagawa Wave"; WEZTERM="Kanagawa (Gogh)"
GTK="Kanagawa-Purple-Dark"
KVANTUM="__fallback__:KvDark"
BTOP="/usr/share/btop/themes/kanagawa-wave.theme"
BAT="Catppuccin Frappe"
NVIM="kanagawa-wave"
```

**19 semantic colour tokens:**

| Tokens | Meaning |
|---|---|
| `BG0 BG1 BG2 BG3` | Backgrounds, darkest → lightest |
| `FG0 FG1 FG2 FG3` | Foregrounds, brightest → dimmest |
| `ACCENT ACCENT2` | Primary and secondary accent |
| `RED ORANGE YELLOW GREEN CYAN BLUE MAGENTA` | Semantic colours |
| `BORDER_ACTIVE BORDER_INACTIVE` | Window borders |

Hex is written **without** a leading `#` — every consumer adds its own.

**Plus seven per-app theme names.** These aren't colours, they're the names of
themes that must already be installed. Two sentinel values exist:

- `BTOP="__generate__"` — no stock btop theme exists, so generate one from the
  palette. Used by catppuccin and rose-pine.
- `KVANTUM="__fallback__:KvDark"` — no Kvantum theme exists for this palette, so
  use a generic dark one and print a warning.

### The two kinds of theming

This distinction explains why some apps match perfectly and others don't:

**Generated from the palette** — no packages required, always an exact match:
Waybar, SwayNC, Hyprland borders and shadow, hyprlock, Rofi, btop, Starship,
zathura, and fzf's colours.

**Name-based** — the theme must be installed as a system package: GTK2/3/4,
Kvantum, xsettingsd, Ghostty, WezTerm, Neovim, bat. If the named theme isn't present,
you get a fallback and a warning.

---

## What is generated

**The table to check before editing any config file.**

`theme-set` writes in three different modes, and the difference matters:

### Fully generated — never hand-edit

The whole file is rewritten. Anything you add is gone on the next switch.

| File | Contains |
|---|---|
| `waybar/tokens/colors.css` | 40 `@define-color` declarations |
| `waybar/tokens/fonts.css` | The bar's three-tier font stack + size (from the font profile) |
| `hypr/modules/colors.lua` | Border and shadow colours |
| `btop/themes/catppuccin.theme`, `btop/themes/rose-pine.theme` | Only these two — the rest use stock system themes |
| `wezterm/theme.txt` | Just the scheme name |
| `~/.local/share/nvim/last_theme.txt` | Just the colorscheme name |
| `~/.local/share/rofi/themes/<slug>.rasi` | Built from `theme/templates/rofi.rasi` |
| `theme/generated/shell.sh` | `BAT_THEME` + `FZF_DEFAULT_OPTS`, sourced by `.zshrc` |
| `theme/state` | Current theme + font + wallpaper. Runtime only, gitignored |

These all carry a header saying so:

```
# Generated by theme-set (gruvbox-material) -- do not edit manually
```

### Partly generated — one region inside a file you own

**This is the dangerous category**, because the file looks hand-written.

| File | Generated part | Yours |
|---|---|---|
| `starship.toml` | Everything **below** `# >>> theme-set palette >>>` (~line 154) | Lines 1–153: the whole prompt layout |
| `ghostty/config` | The single `theme = ` line (line 10) | The other 155 lines |
| `btop/btop.conf` | The `color_theme = ` line | Everything else |
| `rofi/config.rasi` | The `@theme` line at the bottom | Everything above |
| `hyprlock/layouts/layout-dashboard.conf` | The six `$mono_*` lines and `$wall` | The whole layout |
| `gtk-3.0/settings.ini`, `gtk-4.0/settings.ini` | `gtk-theme-name=` | Icons, font, cursor, hinting |
| `~/.gtkrc-2.0` | `gtk-theme-name=` | GTK2 apps. Also written by nwg-look |
| `xsettingsd/xsettingsd.conf` | `Net/ThemeName` | Icon theme, cursor, Xft |
| `Kvantum/kvantum.kvconfig` | `theme=` | *(that's the whole file)* |
| `zathura/zathurarc` | The eight colour lines | Keybindings, scroll step, `recolor` |

### Symlinks — created or deleted

`gtk-4.0/gtk.css`, `gtk-4.0/gtk-dark.css`, `gtk-4.0/assets`

GTK4 resolves themes **by file, not by name**, so these three symlinks point into
the active theme. Themes ship different subsets — and anything the incoming theme
lacks must be *removed*, or a stale link blends the previous theme in.

You can see this working right now: the current theme is Gruvbox-Material-Dark,
which ships no `gtk-dark.css`, so only two of the three links exist.

### Not touched at all

Everything else. `fastfetch`, `mpv`, `htop`, `spicetify`, `spotify-player`,
`thefuck`, `rclone`, `qt5ct`, `qt6ct`, `nwg-look`, `mimeapps.list`, `~/.zshrc`,
`~/.bashrc`, `~/.vimrc`, and all of `nvim/` except the one-line theme file.

### Apps that still drift

Two music clients keep their own colours, because they're niche enough that
adding a generator step isn't worth the maintenance:

| Where | Currently |
|---|---|
| `spotify-player/app.toml` | `theme = "dracula"` |
| `spicetify` `color_scheme` | `Retro` |

> `bat`, `fzf`, `zathura` and GTK2 used to be on this list. They now follow the
> theme — bat and fzf through the generated `theme/generated/shell.sh`, zathura
> and `~/.gtkrc-2.0` through new `sed` steps.
> → [15-gotchas](15-gotchas-and-known-issues.md#bat-fzf-and-zathura-ignored-the-theme)

---

## The 16 steps

`theme-set` is 571 lines of bash. It validates the slug, sources the palette,
**resolves one wallpaper up front** (shared by the desktop and lock screen so
they always match), then runs:

| # | Step | Writes |
|---|---|---|
| 1 | `gen_waybar` | `waybar/tokens/colors.css` — full overwrite |
| 2 | `gen_hypr` | `hypr/modules/colors.lua` — full overwrite |
| 3 | `gen_hyprlock` | `sed` the `$mono_*` + `$wall` lines |
| 4 | `gen_rofi` | generate `<slug>.rasi`, `sed` the `@theme` line |
| 5 | `gen_btop` | generate the theme if `__generate__`, `sed` `color_theme` |
| 6 | `gen_ghostty` | `sed` `theme = `, then force a live reload |
| 7 | `gen_wezterm` | `wezterm/theme.txt` |
| 8 | `gen_starship` | replace the fenced palette block |
| 9 | `gen_gtk` | `sed` both `settings.ini` **and `~/.gtkrc-2.0`**, `gsettings set`, relink GTK4 symlinks |
| 10 | `gen_xsettingsd` | `sed` `Net/ThemeName`, **then `SIGHUP` xsettingsd** |
| 11 | `gen_kvantum` | `sed` `theme=` |
| 12 | `gen_shell` | `theme/generated/shell.sh` — bat + fzf colours |
| 13 | `gen_zathura` | `sed` the eight colour lines in `zathurarc` |
| 14 | `gen_nvim` | `~/.local/share/nvim/last_theme.txt` |
| 15 | `set_wallpaper` | `awww img "$WALLPAPER"` |
| 16 | `reload_all` | signal the running daemons |

Then it writes `theme/state` and prints a per-step ✓/⚠ summary.

**Every step is guarded.** A missing dependency warns and skips rather than
aborting, so a half-installed system still gets a mostly-correct theme. Full
overwrites use `atomic_write()` (write to a temp file, then `mv`), so an
interrupted run can't leave a truncated config.

**Every write is driven purely by the slug — never a patch on top of existing
content.** That makes re-running idempotent, verified byte-identical.

### Three steps worth understanding

**`gen_ghostty`** — Ghostty has no config-reload IPC. No signal, no CLI, nothing.
Its only reload path is the `ctrl+shift+comma` keybinding. So the switcher
enumerates Ghostty windows via `hyprctl clients -j` and **synthesises the
keypress into each one**:

```sh
hyprctl dispatch "hl.dsp.send_shortcut({ mods = \"CTRL SHIFT\", key = \"comma\", window = \"address:$addr\" })"
```

**`gen_hyprlock`** — hyprlang wants `rgba()` with 0–255 components, but the
palette stores hex. So it converts inline:

```sh
rgb() { printf '%d, %d, %d' "0x${1:0:2}" "0x${1:2:2}" "0x${1:4:2}"; }
```

**`reload_all`** — three signals:

```sh
hyprctl reload                    # if Hyprland is running
killall -SIGUSR2 waybar           # waybar's reload signal
swaync-client --reload-css
```

### What updates live vs on next launch

| Live | Next launch |
|---|---|
| Hyprland borders and shadow | Rofi |
| Waybar | btop |
| SwayNC | Qt apps (Kvantum is read at startup) |
| Ghostty (via the synthesised keypress) | Neovim |
| Wallpaper | hyprlock (reads its config when it locks) |
| GTK3, via `gsettings` | zathura |
| X11/XWayland apps, via xsettingsd | New shells (bat + fzf colours) |

> GTK3 used to be only *half* live: `gen_xsettingsd` rewrote the config but never
> signalled xsettingsd, which only re-reads on **SIGHUP** — so XSETTINGS-based
> apps kept the old theme until it was restarted by hand. It now sends the signal.
> → [15-gotchas](15-gotchas-and-known-issues.md#xsettingsd-was-written-but-never-reloaded)

---

## The pickers

### `theme-pick` — `SUPER + W`

A GTK4 coverflow carousel. The highlighted theme's cover image sits large in the
middle, neighbours shrink away to either side. `←` `→` browse, `Enter` applies,
`Esc` cancels.

Cover images come from `~/Pictures/Wallpapers/<slug>/theme-<slug>.{png,jpg,…}`,
downscaled once and cached in `~/.cache/theme-pick/<slug>.png`. The originals
reach 13 megapixels — too slow to decode on every launch. Delete the cache
directory to force a rebuild.

⚠ **The covers are hand-made.** `theme-fetch-wallpapers` does *not* create them —
seven of the eight are symlinks to one of the wallpapers beside them, made by
hand. A new theme without one shows a flat accent swatch instead of an image.
The "Adding a theme" checklist in `theme/README.md` doesn't mention this.

### `wall-pick` — `SUPER + SHIFT + W`

The same carousel one level down: the wallpapers **inside** the active theme's
folder. Changes the image without disturbing the palette. Pass a slug to browse a
different theme's folder.

### `wall-set` — command line

```sh
wall-set ~/Pictures/Wallpapers/nord/maze.png   # full path
wall-set nord/Minimal-Nord.png                 # slug/filename
wall-set salty_mountains.png                   # searched in the current theme
wall-set --random                              # random from the current theme
wall-set --list                                # what's available
```

Updates `theme/state` and hyprlock's `$wall` so the lock screen follows.

### `wall-audit` — quality control

The wallpaper collection follows one rule: **mean luminance ≤ 70**, dark enough
that a random pick never lights up the room. Judging that by eye is unreliable —
a photo can read "dark" and still average 110 because of a bright sky.

```sh
wall-audit                    # audit the current theme's folder
wall-audit --all              # every theme
wall-audit --json             # machine-readable
wall-audit --threshold 85     # a different cutoff
```

Three metrics, all computed on a 120px thumbnail (within ~1% of full-resolution
means, at a fraction of the cost):

| Metric | Meaning |
|---|---|
| `lum` | Mean Rec.709 luminance, 0–255 — the number the rule is about |
| `sat` | Mean HSV saturation — high values read as "funky" when paired with high luminance |
| `bright%` | Share of pixels above lum 170 — catches a dark image with one blown-out region, which a mean alone hides |

### `theme-fetch-wallpapers`

One-time downloader — 3 to 11 hand-picked wallpapers per theme, from raw GitHub
URLs. Skips files that already exist unless `--force`. Guards against a server
returning an HTML error page with a 200 by requiring the result to exceed 10 KB.

Drop your own images into `~/Pictures/Wallpapers/<slug>/` any time — `theme-set`
only cares that the folder isn't empty.

---

## Adding a theme

1. **Copy a palette.** `cp theme/palettes/nord.sh theme/palettes/mytheme.sh` and
   fill in all 19 tokens from the theme's upstream palette.

2. **Set the per-app names**, checking availability first:

   ```sh
   ghostty +list-themes | grep -i mytheme
   ls /usr/share/themes          # GTK
   ls /usr/share/Kvantum         # Qt
   ls /usr/share/btop/themes     # btop
   ```

   Use `BTOP="__generate__"` if there's no btop theme, and
   `KVANTUM="__fallback__:KvDark"` if there's no Kvantum one.

3. **Register the slug.** ⚠ Adding the palette file is *not enough* — add it to
   the `THEMES=(...)` array at `theme/bin/theme-set:19`:

   ```sh
   THEMES=(catppuccin dracula everforest gruvbox-material kanagawa nord rose-pine tokyo-night mytheme)
   ```

4. **Add wallpapers** — either drop images into
   `~/Pictures/Wallpapers/mytheme/`, or add URLs to the `SOURCES` array in
   `theme-fetch-wallpapers`.

5. **Make a cover image** so `theme-pick` shows something:

   ```sh
   cd ~/Pictures/Wallpapers/mytheme && ln -s some-wallpaper.png theme-mytheme.png
   ```

6. **Check the contrast.** Several mapping bugs in this config were only caught
   by measuring, not by looking. `wall-audit mytheme` for the wallpapers, and
   verify the Waybar body text (`secondary_fixed_dim` on `surface_container`)
   clears 4.5:1.

---

## Where the scripts live

```
~/.config/theme/
├── palettes/<slug>.sh       ★ source of truth
├── templates/rofi.rasi        pristine rofi theme; colours substituted in
├── bin/
│   ├── theme-set              the orchestrator (571 lines)
│   ├── theme-pick             GTK4 theme carousel (454)
│   ├── theme-fetch-wallpapers wallpaper downloader (172)
│   ├── wall-set               change wallpaper only (123)
│   ├── wall-pick              wallpaper carousel (465)
│   └── wall-audit             brightness measurement (220)
└── state                      runtime; gitignored
```

`bin/` is symlinked into `~/.local/bin`, so the scripts live in the repo and are
still on your `$PATH`:

```console
$ ls -l ~/.local/bin
theme-set  -> /home/gaurab/.config/theme/bin/theme-set
theme-pick -> /home/gaurab/.config/theme/bin/theme-pick
wall-set   -> /home/gaurab/.config/theme/bin/wall-set
…
```

⚠ **But Hyprland's `PATH` doesn't include `~/.local/bin`**, which is why
`binds.lua` calls them by absolute path. See
[02-hyprland.md § The PATH trap](02-hyprland.md#the-path-trap).

> `wall-set`, `wall-pick` and `wall-audit` went uncommitted for a while; they are
> tracked now. See
> [15-gotchas](15-gotchas-and-known-issues.md#everything-was-uncommitted-and-some-of-it-untracked).

---

## Editing the Rofi look

`theme/templates/rofi.rasi` is the pristine template. `gen_rofi()` substitutes
exactly **five** lines into it — `bg0`, `bg1`, `fg0`, `accent-color`,
`urgent-color` — and copies everything else through unchanged.

So: **edit the template to change font, width, line count or padding.** Those
flow into all eight generated themes on the next switch.

```rasi
font: "FiraCode Nerd Font Medium 12";
window   { width: 480; }
listview { lines: 8; columns: 1; }
```

Do **not** edit the five colour lines there (overwritten), and do not edit
`~/.local/share/rofi/themes/<slug>.rasi` (regenerated wholesale).

---

## Known limitations

**Qt apps don't match on six of eight themes.** Only catppuccin and
gruvbox-material have real Kvantum themes; the rest fall back to a generic dark
one. There's nothing to install — no Kvantum theme exists for them. Closing this
gap means hand-authoring Kvantum SVG themes.

**Urgent workspaces on nord** sit at 2.46:1 contrast, because nord's red
(`#bf616a`) is muted by design and the palette has no brighter alternative.

**WezTerm is not installed**, so its scheme names are unverified live. They come
from the same upstream source Ghostty uses and match byte-for-byte.

**`nwg-look` no longer fights this system.** All five of its export flags used to
be enabled, so running it rewrote exactly the files and symlinks `theme-set` owns
and silently desynced the desktop from `theme/state`. They're now all `false` —
nwg-look still previews themes, `theme-set` owns the files.
→ [15-gotchas](15-gotchas-and-known-issues.md#nwg-look-silently-fought-theme-set)

---

**Next:** [07-lockscreen-and-idle.md](07-lockscreen-and-idle.md).
