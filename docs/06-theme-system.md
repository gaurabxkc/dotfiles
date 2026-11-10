# 06 — The theme system

One command repaints the entire desktop. Ten themes, and every one of them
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
theme-set --list           # list all ten, current one starred
theme-set kanagawa         # switch
theme-set kanagawa         # re-run: same colours, new random wallpaper

theme-pick                 # visual picker — SUPER + W
wall-pick                  # wallpaper picker for the current theme — SUPER + SHIFT + W
wall-set --random          # new wallpaper, same colours
wall-set --list            # what's available
wall-audit                 # check wallpapers aren't too bright

theme-fetch-wallpapers     # one-time download; --force to re-fetch
wall-gen                   # draw the typeset wallpapers from the palettes
```

The ten themes:

`catppuccin` · `dracula` · `everforest` · `gruvbox-material` · `kanagawa` ·
`monochrome` · `nord` · `osaka-jade` · `rose-pine` · `tokyo-night`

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
  palette. Used by catppuccin, osaka-jade and rose-pine.
- `BAT="__generate__"` — same idea, and the more common case: seven of the ten
  palettes had been naming a bat theme that was merely *close*. Only catppuccin,
  dracula and nord name a real match; the rest generate. See
  [08-shell.md](08-shell.md#-bat-stopped-being-a-guess).
- `KVANTUM="__fallback__:KvDark"` — no Kvantum theme exists for this palette, so
  use a generic dark one and print a warning.

### The two kinds of theming

This distinction explains why some apps match perfectly and others don't:

**Generated from the palette** — no packages required, always an exact match:
Waybar, SwayNC, Hyprland borders and shadow, hyprlock, Rofi, btop, Starship,
zathura, and fzf's colours.

Three of those live **outside the repo** — the two Spotify files and
`~/.local/share/rofi/themes/`. Same rule in each case: a file rewritten
wholesale on every switch does not belong in git. `brave-theme/` sits under
`theme/generated/`, which is already gitignored.

**Name-based** — the theme must be installed as a system package: GTK2/3/4,
Kvantum, xsettingsd, Ghostty, WezTerm, Neovim, bat. If the named theme isn't present,
you get a fallback and a warning. Two names are supplied by this repo rather
than by a package, because osaka-jade has no upstream terminal scheme:
`ghostty/.config/ghostty/themes/osaka-jade` and the `config.color_schemes` block
in `wezterm.lua` — see [09-terminals.md](09-terminals.md).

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
| `btop/themes/catppuccin.theme`, `btop/themes/osaka-jade.theme`, `btop/themes/rose-pine.theme` | Only these three — the rest use stock system themes |
| `wezterm/theme.txt` | Just the scheme name |
| `~/.local/share/nvim/last_theme.txt` | Just the colorscheme name |
| `~/.local/share/rofi/themes/<slug>.rasi` | Built from whichever `theme/templates/rofi-<launcher>.rasi` the launcher profile names |
| `waybar/config.jsonc`, `waybar/tokens/shape.css` | Built from the bar profile |
| `starship.toml` | The prompt profile's template + the generated palette block |
| `swaync/config.json` | Four keys only (`widgets`, the two widths, `positionX`) from the panel profile |
| `theme/generated/shell.sh` | `BAT_THEME` + `FZF_DEFAULT_OPTS`, sourced by `.zshrc` |
| `theme/generated/brave-theme/manifest.json` | A Chromium theme extension. Brave loads it via `--load-extension` in `brave-flags.conf` |
| `~/.config/bat/themes/desk.tmTheme` | A TextMate theme, when the palette says `BAT="__generate__"` |
| `~/.config/yazi/flavors/desk.yazi/flavor.toml` + `tmtheme.xml` | yazi's colours; the tmTheme is the same file bat gets |
| `~/.config/eza/theme.yml` | eza's filekinds, perms, sizes, git status |
| `~/.config/git/theme.gitconfig` | git's diff/status/branch colours, `[include]`d from `~/.gitconfig` |
| `~/.config/spotify-player/theme.toml` | One `[[themes]]` palette table, selected by `theme = "desk"` in the hand-owned `app.toml` |
| `theme/state` | Current theme, one line per axis, and the wallpaper. Runtime only, gitignored |

These all carry a header saying so:

```
# Generated by theme-set (gruvbox-material) -- do not edit manually
```

### Generated *and* gitignored — the four that git never sees

A file being generated and a file being **tracked by git** are different
questions, and getting them confused caused a real bug.

Because these files are rewritten on every theme switch, tracking them meant
`git status` was *never* clean. Eleven files would show as modified after any
switch. That sounds cosmetic, but it means genuine problems hide in the noise —
and one did: `hypr/scripts/lock.sh` sat **untracked for days** while
`hypridle.conf` depended on it, so a fresh clone of this repo produced a machine
whose screen lock was broken. Nobody noticed, because `git status` was always
noisy anyway.

So the loudest four are now in `.gitignore`:

| File | Why it is safe to ignore |
|---|---|
| `waybar/tokens/colors.css` | 51 lines of churn per switch, all regenerated |
| `waybar/config.jsonc` | Rebuilt from the bar profile |
| `hypr/modules/colors.lua` | Rebuilt from the palette |
| `hyprlock/layouts/wall.conf` | Rewritten on **every wallpaper roll** — and since the lock screen rolls the wallpaper, that is several times a day |

`install.sh` runs `theme-set` after stow, so a fresh clone generates all four on
the way up. See [17-install.md](17-install.md).

**Two deliberate exceptions**, both worth knowing because they look inconsistent:

- **`starship.toml` is generated but stays tracked.** `starship` is a
  *single-file* stow package — the whole package is just
  `starship/.config/starship.toml`. Ignore that file and a fresh clone leaves
  stow an empty directory to link, so `theme-set` would write
  `~/.config/starship.toml` as a **real file outside the repo**, silently
  breaking the dotfiles model for it. The other four sit inside
  directory-symlinked packages (`.config/waybar`, `.config/hypr`), where a
  missing file still resolves into the working tree. Its churn is the price.

- **`hyprlock/layouts/layout-dashboard.conf` keeps a `$wall` line** even though
  `wall.conf` overrides it. That is a fallback: a missing `source =` is a
  *non-fatal* hyprlang error — hyprlock logs it and carries on — so a fresh
  clone locks with a real background before `wall-set` has ever run.

**The rule of thumb:** if a file is 100% generated *and* lives inside a package
whose directory is symlinked, it can be ignored. If it is the only file in its
package, it must stay tracked.

### Partly generated — one region inside a file you own

**This is the dangerous category**, because the file looks hand-written.

| File | Generated part | Yours |
|---|---|---|
| `starship.toml` | Everything **below** `# >>> theme-set palette >>>` (~line 154) | Lines 1–153: the whole prompt layout |
| `ghostty/config` | The single `theme = ` line (line 10) | The other 155 lines |
| `btop/btop.conf` | The `color_theme = ` line | Everything else |
| `rofi/config.rasi` | The `@theme` line at the bottom | Everything above |
| `hyprlock/layouts/layout-dashboard.conf` | The six `$mono_*` lines | The whole layout. **`$wall` no longer lives here** — see below |
| `gtk-3.0/settings.ini`, `gtk-4.0/settings.ini` | `gtk-theme-name=` | Icons, font, cursor, hinting |
| `~/.gtkrc-2.0` | `gtk-theme-name=` | GTK2 apps. Also written by nwg-look |
| `xsettingsd/xsettingsd.conf` | `Net/ThemeName` | Icon theme, cursor, Xft |
| `Kvantum/kvantum.kvconfig` | `theme=` | *(that's the whole file)* |
| `fastfetch/config.jsonc` | the four `display.color` keys, nine `logo.color` slots, `user`/`at`/`host`, and each module's **quoted** `green`/`yellow`/`red` | the other ~300 lines: modules, icons, ordering |
| `~/.gitconfig` | nothing — but it carries the `[include]` that pulls in the generated file | all of it |
| `zathura/zathurarc` | 27 colour lines + `set font`, all marked `[gen]` | Options, keybindings, comments — the other ~190 lines |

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

| Where | Currently | Why |
|---|---|---|
| `spicetify` `color_scheme` | `Marketplace` | **deliberate** — the Marketplace theme is the one wanted, and following the palette would mean giving it up. See [11-apps-and-cli.md](11-apps-and-cli.md#the-official-client-keeps-its-own-theme-on-purpose) |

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
| 13 | `gen_zathura` | `sed` 27 colour lines + `set font` in `zathurarc` |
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
nine of the ten are symlinks to one of the wallpapers beside them, made by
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

### `wall-gen` — drawing wallpapers from the palette

The collection started from one hand-made image: a single equation, Computer
Modern on a flat field. Measuring it showed it was not improvised — the
background was rose-pine's `BG0` to the byte, the glyphs its `FG0`, and the ink
box sat dead centre at half the frame width. `wall-gen` turns that into a rule
and draws the rest of the collection from it, so wallpapers come out of
`palettes/<slug>.sh` the way `tokens/colors.css` already does.

```sh
wall-gen                    # every theme, skipping what exists
wall-gen rose-pine          # one theme
wall-gen --force            # redraw over existing files
wall-gen --list             # what would be written, and where
wall-gen --size 3840x2400   # default is 2560x1600
wall-gen --out DIR          # somewhere other than ~/Pictures/Wallpapers
```

Four per theme, 36 in all: two equations, one engineering line diagram, and one
other piece — an oversized glyph, a line of type, or Devanagari. Content is
matched to the palette's character, and leans on civil engineering: Manning's
equation under everforest, Euler buckling under dracula, Terzaghi's bearing
capacity under tokyo-night, the wave equation under kanagawa, Rankine's active
pressure under osaka-jade.

| Role | Token | |
|---|---|---|
| field | `BG0` | flat, so these land near lum 25 — far inside the ≤ 70 rule |
| type | `FG0` | the expression itself |
| the result | `ACCENT` | the right-hand side; on a definition, the term defined; in a diagram, the one curve it exists to show |
| structure | `FG2` | beams, axes, towers |
| furniture | `FG3` | dimension lines, hatching, ground |

⚠ **One palette does not use its `BG0` as drawn.** `BG0` is chosen to sit under
an editor's text, not to be an empty field, and measured across the ten it
runs:

```
monochrome 13.0   catppuccin 17.7   osaka-jade 18.9   kanagawa    22.5
tokyo-night 22.6  rose-pine  24.4   everforest 34.2   dracula     34.5
gruvbox    40.0   nord       51.6
```

Eight span 17.7–40.0. Monochrome's `#0d0d0d` sits below that and is left alone —
the trigger is one-sided, and a field darker than the band is still a field.
nord's `#2e3440` sits 22 above the top of it, and its wallpapers came out
washed — the same ink with far less behind it to push against. So `field()` in `bin/wall-gen` scales a `BG0` above `FIELD_TRIGGER`
(40.0, the band's top) toward black until it reaches `FIELD_TARGET` (34.0,
where everforest and dracula sit). Nord becomes `#1e222a`, and `FG0` on it goes
from 10.8:1 to 13.8:1 — matching rose-pine's 13.4:1.

Trigger and target are deliberately two numbers. The trigger is the band's top
so only a real outlier moves — gruvbox's `#282828` sits exactly *on* 40.0 and
is left alone, being that theme's signature — and the target is the band's dark
cluster so what does move lands in the middle rather than on the edge it was
just pulled off. Scaling takes lightness only and leaves hue, so nord stays its
own blue-grey rather than turning into a neutral. **This changes the art only** —
the palette is untouched and `BG0` still means what it means everywhere else.

**There is no TeX on this machine** — no `pdflatex`, no `dvipng`, no
`matplotlib`. `lib/mathtype.py` is a miniature of it: a parser for a LaTeX
subset, a TeX-style box model (`w`/`a`/`d`, positioned by baseline), and a
Cairo renderer over CMU Serif, which is the same Computer Modern the original
used. It does fractions, radicals that grow to fit, limits over a summation,
and TeX's inter-atom spacing. `lib/walldraw.py` holds the diagrams, one
function each.

Composition is measured, never guessed. Each piece is laid out at a nominal
size onto a `RecordingSurface`, which reports true ink bounds without
rasterising; only then is the scale chosen — ink ≤ 66% of frame width and
≤ 45.5% of its height — and the **ink** box centred, not the layout box, whose
side bearings would push it visibly off centre. Hinting is off throughout, so
that measurement stays exact under the final scale.

⚠ **The catalogue lives in `bin/wall-gen` itself**, one line per image. Adding a
wallpaper is adding a line:

```python
("euler-identity", {"math": r"e^{i\pi} + 1 = \a{0}"}),
("mohrs-circle",   {"diagram": "mohrs-circle", **TALL}),
("measure-twice",  {"prose": ["measure twice.", r"\a{build} once."]}),
```

`\a{...}` is the accent span. `width` and `height` override the frame fractions
for a piece whose proportions need it — Terzaghi's three terms on one line, or a
diagram of stacked panels that is inherently tall.

Non-destructive, like `theme-fetch-wallpapers`: it writes only the filenames in
its own catalogue, never deletes, skips what exists unless `--force`, and
leaves the hand-made `theme-<slug>.*` cover symlinks alone. Two `--force` runs
produce byte-identical files.

### `prompt-pick` — `SUPER + CTRL + P`, and the twelve prompts

Nothing on these cards is a mockup: starship is **run** against each profile's
template plus the live palette block, and its real ANSI output is drawn with
Pango. So the card is the prompt.

The twelve differ by shape and content, never by colour — colour is the
palette's job. The first split is whether a profile fills a background at all,
because that is the difference you see before you read anything:

**Filled — six, and each has a different silhouette:**

| Prompt | |
| --- | --- |
| `powerline` | one unbroken bar; `` chevron joins; five colours picked for contrast |
| `rainbow` | the same bar, warm-to-cool sweep dropping into two greys so it fades out rather than ending bright — after fang2hou's gruvbox-rainbow and starship's preset of that name |
| `tokyo` | a `░▒▓` dither lead-in and round `` caps instead of chevrons: overlapping lozenges, colours descending into the terminal background — after starship's tokyo-night preset |
| `capsule` | separate rounded lozenges, `` `` caps, gaps of bare terminal between them |
| `ribbon` | one band edge to edge across the terminal; coloured *text* on a single background |
| `slant` | one bar cut on the diagonal, `` joins, colours walking the palette in hue order |

**Unfilled — six, and they differ by where information goes rather than by
shape.** Several genuinely do look alike in a directory with no repo, no
language and no remote context; that is the design, not a bug, but it is also
why the filled four exist:

| Prompt | |
| --- | --- |
| `two-line` | a `╭─`/`╰─` frame |
| `pure` | path, branch, caret; nothing else |
| `rule` | split line — where you are on the left, what you are working with on the right, a `─` fill between |
| `bracketed` | every segment in brackets, **no glyphs at all**; verified to emit zero non-ASCII |
| `jetpack` | path and caret only; everything else in a real `right_format` |
| `context` | ordinary on the left; ssh host, k8s, docker, AWS, nix and direnv on the right, and nothing at all when none is live |

#### How a background gets drawn

Three mechanisms, none of them obvious from starship's own docs:

- **Chevron and diagonal joins** are a glyph printed with `fg:` set to the
  segment *behind* it and `bg:` to the segment *ahead*: `[](fg:blue bg:green)`.
  They live in `format`, not in any module — so a module with nothing to say
  leaves its two joins adjacent and its colour survives as a one-column sliver.
  `slant` documents this and leans into it; folding a join into a module's own
  `format` only moves the problem, since the join needs the previous segment's
  colour and the previous segment can be gated too.
- **Capsule caps** are the same idea with only `fg:` set, so the terminal
  background shows through the unpainted half. ⚠ Both caps must sit inside
  **one** module's `format`. Split the pair across two modules — opening cap on
  `git_branch`, closing cap on `git_status` — and a clean repo leaves the pill
  hanging open. `capsule` is therefore one pill per *module*, not per group.
- **A full-width band** is `[fill] symbol = " "` with `style = "bg:surface0"`.
  Fill pads to the real terminal width, so painting *its* background carries the
  band past the left group, through the empty middle and into the right group,
  ending exactly at the last column. Measured: flush at widths 50 through 200.
  Below about 43 columns the fill goes to zero and the band shrinks to its
  content rather than wrapping.
- **A dither lead-in** — `tokyo`'s `░▒▓` — is three Block Elements (U+2591–2593)
  drawn as foreground with no background, so the bar fades up out of the
  terminal instead of starting on a hard edge. Not Nerd Font glyphs, so they
  render even where icon coverage is missing.

#### git_status markers live in one file

`templates/git-markers.toml` holds the whole marker set. A template asks for it
with `# @git-markers@` inside its `[git_status]` table; `gen_starship` splices
the file in when theme-set writes `starship.toml`, and `prompt-pick`'s
`expand_markers()` does the same when it renders a card — without that second
one the cards would show starship's defaults while the live prompt showed the
octicons, which is exactly the drift a real-render card exists to prevent.
`bracketed` has no placeholder; it promises ASCII and keeps its own.

The set is the **octicon diff family** — boxed marks for the working tree,
circled marks for untracked and conflicted, arrows for the remote — chosen so
the marks read as one vocabulary instead of as punctuation.

- ⚠ **Every marker carries a leading space.** A Nerd Font icon draws roughly two
  cells of ink while advancing one cell, so three of them packed tight overlap
  into a smudge. Leading rather than trailing, because a trailing space collides
  with the space the *next* module already puts in front of itself and leaves a
  double gap. Every template's `git_status` format is written with no leading
  space of its own, and `powerline` and `context` had their `git_branch`
  trailing space moved for the same reason.
- ⚠ **starship's defaults are not font-safe here.** `ahead`, `behind`,
  `diverged` and `deleted` default to U+21E1, U+21E3, U+21D5 and U+2718, and
  **none of the four is in JetBrainsMono Nerd Font**. Under the `jetbrains` and
  `plain` font profiles they were being drawn by a fontconfig fallback at
  whatever metrics that font had. Every glyph in `git-markers.toml` was checked
  against all three font profiles' charsets.

A template names **colours only by palette name**, never a hex value — that is
what lets twelve prompts and ten palettes coexist without 120 files. The
generated block defines exactly these, and they are the only legal names:

```
crust mantle base surface0 surface1 surface2
text subtext1 subtext0 overlay0 overlay1 overlay2
red maroon peach orange yellow green teal sky
sapphire blue lavender purple pink flamingo rosewater
```

**The right-hand side needs no shell configuration.** `starship init zsh`
already wires `RPROMPT` with `--terminal-width="$COLUMNS"`, so both `$fill` and
`right_format` work in a live shell as shipped. Two consequences the picker has
to handle, and did not before these profiles existed:

- ⚠ **`$fill` stretches to whatever `--terminal-width` it is handed, and
  starship's default is 80.** A card holds about 51 characters of the active
  mono font, so `rule` drawn at the default would run half a card past its own
  edge. `card_columns()` measures the real advance width of the card's font and
  passes it, so the rule ends exactly where the card does.
- ⚠ **The right prompt is a separate process.** `starship prompt` emits only
  the left side; the right needs `starship prompt --right`. Without that second
  call `jetpack` would appear on its card as a bare path and a caret — the half
  that makes it look like every other minimal prompt. Profiles with no
  `right_format` return empty, so the nine others pay only for the extra process.
- ⚠ **`--cmd-duration=0` flattens the cards.** With a zero the duration segment
  is suppressed in every profile, and the ones that differ mainly by where they
  put their trailing information all collapse to the same path-and-caret line.
  `SAMPLE_DURATION` is above every profile's `min_time`, so the segment is drawn
  and the cards differ from one another the way the live prompts do.

The card draws the right prompt on its **waiting** copy only, not on the copy
that already has a command typed after it. That is not a shortcut — zsh erases
`RPROMPT` when the line is accepted, so drawing it beside a submitted command
would show a state the shell never actually holds.

⚠ **Transient prompts are not available.** starship implements them for fish,
PowerShell, cmd and bash-with-ble.sh only; **zsh is not on the list**. It is the
most-requested thing in every "share your setup" thread, and it cannot be had
from starship here. Recorded so it does not get re-proposed.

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
   THEMES=(catppuccin dracula everforest gruvbox-material kanagawa nord osaka-jade rose-pine tokyo-night mytheme)
   ```

4. **Add wallpapers** — three ways, and `wall-gen` is the one that needs
   nothing from the internet:

   ```sh
   wall-gen mytheme     # draws four, straight from the palette you just wrote
   ```

   ⚠ It only draws themes that have a `CATALOGUE` entry in `bin/wall-gen`, so
   add a block for the slug first — copy another theme's four lines and change
   the equations to ones that suit the palette. Otherwise: drop images into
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
├── palettes/<slug>.sh       ★ source of truth for colour
├── fonts/<slug>.sh            families + sizes
├── bars/<slug>.sh             waybar modules + geometry
├── launchers/<slug>.sh        which rofi template to render
├── prompts/<slug>.sh          which starship body to render
├── panels/<slug>.sh           swaync widgets + width
├── templates/
│   ├── rofi-<slug>.rasi       one per launcher profile
│   └── starship-<slug>.toml   one per prompt profile
├── lib/
│   ├── carousel.py            the coverflow engine every picker runs on
│   ├── palette.py             palette + state reading, with no Gtk import
│   ├── mathtype.py            LaTeX-subset math typesetter on Cairo
│   └── walldraw.py            the wallpaper line diagrams
├── bin/
│   ├── theme-set              the orchestrator
│   ├── theme-pick             GTK4 theme carousel
│   ├── bar-pick               drawn waybar mockups
│   ├── launcher-pick          drawn rofi mockups
│   ├── prompt-pick            real starship output, drawn with Pango
│   ├── panel-pick             drawn swaync mockups
│   ├── theme-fetch-wallpapers wallpaper downloader
│   ├── wall-set               change wallpaper only
│   ├── wall-pick              wallpaper carousel
│   ├── wall-audit             brightness measurement
│   └── wall-gen               draws wallpapers from the palette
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

Rofi's layout is its own axis now: `theme/launchers/<slug>.sh` names a template,
and `theme/templates/rofi-<slug>.rasi` is that template. Three ship — `squared`
(the original), `spotlight` and `grid` — and `launcher-pick` (`SUPER + CTRL + R`)
switches between them.

`gen_rofi()` substitutes exactly **six** lines into whichever template is active
— `font`, `bg0`, `bg1`, `fg0`, `accent-color`, `urgent-color` — and copies
everything else through unchanged.

So: **edit the template to change font, width, line count or padding.** Those
flow into all ten generated themes on the next switch.

```rasi
font: "FiraCode Nerd Font Medium 12";
window   { width: 480; }
listview { lines: 8; columns: 1; }
```

Do **not** edit the five colour lines there (overwritten), and do not edit
`~/.local/share/rofi/themes/<slug>.rasi` (regenerated wholesale).

---

## Known limitations

**Qt apps don't match on eight of ten themes.** Only catppuccin and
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
