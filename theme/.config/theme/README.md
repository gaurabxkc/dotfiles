# Desktop theme switcher

One command repaints the whole desktop. Eight themes, each with a folder of matching
minimal wallpapers -- one is picked at random every time you switch.

```sh
theme-set                  # print current theme + font
theme-set --list           # list all 8, current one starred
theme-set kanagawa         # switch

# fonts -- families and sizes, the same idea one axis over
theme-set --list-fonts     # iosevka, jetbrains, plain
theme-set --font jetbrains # switch font, keep theme AND wallpaper
theme-set nord --keep-wallpaper
theme-fetch-wallpapers     # one-time; --force to re-download
theme-pick                 # GUI carousel; ← → to browse, ↵ to apply

# wallpaper only -- palette untouched
wall-pick                  # GUI carousel over the current theme's wallpapers
wall-set --random          # or a path, or slug/name.png, or a bare filename
wall-set --list
wall-audit [--all|--json]  # mean luminance check; the collection rule is <= 70
```

Themes: `catppuccin` `dracula` `everforest` `gruvbox-material` `kanagawa` `nord`
`rose-pine` `tokyo-night`

Fonts: `iosevka` `jetbrains` `plain`. `desk-font` is the rofi picker for them
(`SUPER + ALT + W`); see [`desk/`](../../../desk/.config/desk/README.md).

## How it works

Each theme is **19 semantic colour tokens** in `palettes/<slug>.sh` — the single
source of truth. Every other config is regenerated from it on each switch, so
nothing is hand-maintained per theme.

```
~/.config/theme/
  palettes/<slug>.sh    19 colour tokens + per-app theme names
  fonts/<slug>.sh       font families + sizes
  templates/rofi.rasi   pristine rofi template (colours substituted in)
  bin/theme-set         the orchestrator
  bin/theme-pick        GTK4 coverflow picker -- the highlighted theme's cover
                        image sits large in the middle, neighbours shrink away to
                        either side; applying execs theme-set with the slug
  bin/theme-fetch-wallpapers
  bin/wall-set          change the wallpaper only, keep the palette
  bin/wall-pick         the same carousel one level down: the wallpapers inside
                        the ACTIVE theme's folder. Bound to SUPER + SHIFT + W
  bin/wall-audit        measure mean luminance / saturation / bright% so the
                        "dark enough" rule is checked rather than eyeballed
  state                 current theme + font + wallpaper (gitignored, runtime only)
  generated/shell.sh    BAT_THEME + FZF_DEFAULT_OPTS, sourced by ~/.zshrc
                        (gitignored, regenerated every switch)
```

`bin/` is symlinked into `~/.local/bin`, so the scripts live in the repo and are
still on `$PATH`. `theme-pick` is bound to `SUPER + W` in
`~/.config/hypr/modules/binds.lua`.

Wallpapers live outside the repo, one folder per theme:
`~/Pictures/Wallpapers/<slug>/*.{png,jpg,jpeg,webp}`. `theme-fetch-wallpapers`
downloads 3-5 hand-picked minimal wallpapers into each folder; `theme-set` picks
one at random from the current theme's folder on *every* run, including
re-applying the same theme, so the desktop doesn't look identical every switch.
Hyprlock reuses that same pick (both read the one `$WALLPAPER` resolved per run),
so lock screen and desktop always match each other. Drop your own image(s) into
a theme's folder any time — `theme-set` only cares that the folder has files in it.

Every step is guarded: a missing dependency warns and skips rather than aborting,
and each run prints a per-step ✓/⚠ summary. Every write is a full overwrite driven
purely by the slug — never a patch — so re-running is idempotent (verified
byte-identical).

### Token schema

```
BG0 BG1 BG2 BG3      backgrounds, darkest → lightest
FG0 FG1 FG2 FG3      foregrounds, brightest → dimmest
ACCENT ACCENT2       primary + secondary accent
RED ORANGE YELLOW GREEN CYAN BLUE MAGENTA
BORDER_ACTIVE BORDER_INACTIVE
```

Plus per-app theme names: `GHOSTTY` `WEZTERM` `GTK` `KVANTUM` `BTOP` `NVIM` `BAT`.

### Font schema

A font profile is families and sizes the way a palette is colours. Both are
sourced per run; the only name they share is `NAME`.

```
MONO MONO_STYLE       terminal face + ghostty's font-style
MONO_PROPO            the proportional Nerd cut -- waybar's block-glyph tier
UI                    proportional face for waybar
UI_GTK                proportional face for GTK 2/3/4 and xsettingsd
ROFI ROFI_STYLE       launcher face
SIZE_TERM SIZE_BAR SIZE_GTK SIZE_ROFI
```

`--font` implies `--keep-wallpaper`: changing typeface should not also reshuffle
the desktop background. Fonts are checked with `fc-list` before being written --
fontconfig *substitutes* a missing family rather than failing, so an unchecked
name renders as something else with no error anywhere. That is exactly what had
been happening: the rofi template asked for `FiraCode Nerd Font`, which is not
installed here, and had been silently resolving to Noto Sans.
`BTOP="__generate__"` means generate the theme file from the palette instead of
pointing at a bundled one. `KVANTUM="__fallback__:KvDark"` means no dedicated
Kvantum theme exists, so use a generic one and warn.

## What it themes

**Generated from the palette** (no packages needed): waybar, swaync (imports
waybar's tokens), hyprland borders/shadow, hyprlock, rofi, btop, starship,
zathura, and fzf's colours.

**Generated from the font profile:** `waybar/tokens/fonts.css`, ghostty's
family/style/size, GTK 2/3/4 `gtk-font-name`, xsettingsd's `Gtk/FontName`, and
the rofi theme's `font:`.

**Name-based** (needs the theme installed): GTK2/3/4, kvantum, xsettingsd,
ghostty, wezterm, nvim, bat.

**Live reload:** hyprland, waybar, swaync, GTK3, xsettingsd, ghostty, wallpaper.
**Next launch only:** rofi, btop, Qt apps, nvim, hyprlock, zathura, new shells.

> xsettingsd only re-reads its config on SIGHUP, so `gen_xsettingsd` sends one.
> Without it, X11/XWayland apps taking the theme via XSETTINGS kept the previous
> one until xsettingsd was restarted by hand — which is why "GTK3 reloads live"
> was only ever half true.

## Gotchas worth remembering

- **Hyprland config is Lua** (v0.56+). `modules/colors.lua` is `dofile`'d by
  `decorations.lua` — deliberately not `require`, which would cache values in
  `package.loaded` across `hyprctl reload`. Dispatchers are Lua too:
  `hyprctl dispatch 'hl.dsp.send_shortcut({ mods = ..., key = ..., window = ... })'`.
- **Ghostty does not watch its config.** Its only reload path is the
  `ctrl+shift+comma` keybind, with no CLI/IPC, so the switcher synthesises that
  keypress into each ghostty window via Hyprland.
- **GTK4 resolves themes by file, not name** — three symlinks in `~/.config/gtk-4.0`.
  Themes ship different subsets (some have no `assets/`, some no `gtk-dark.css`),
  so anything the incoming theme lacks must be *removed*, or a stale link blends
  the previous theme in.
- **`~/.config/hyprlock/colors.conf` is dead code**, and `hypr/hyprlock.conf` no
  longer sources it. The active layout is `layouts/layout-dashboard.conf`, which
  defines its palette inline and referenced nothing from it. The file itself
  stays because the unused `hyprlock/music.conf` entry point still sources it.
- **Waybar's window is transparent**, so `surface_container` is the only backdrop
  behind module text. Contrast was measured with WCAG across all 8 themes; body
  text is 7.26:1–12.50:1. Don't map it to a lighter shade without re-checking.
- **`~/.config/nvim` and `ghostty/shaders` are separate git repos** and are
  gitignored here.
- **Hyprland's own `PATH` has no `~/.local/bin`**, so anything a keybind runs must
  be an absolute path -- `exec_cmd("theme-pick")` fails silently, with no error
  anywhere. Same applies inside the scripts: `theme-pick` calls `theme-set` by
  full path.
- **`theme-pick` re-execs itself with `LD_PRELOAD=/usr/lib/libgtk4-layer-shell.so`.**
  gtk4-layer-shell must load before libwayland-client, and importing `gi`'s Gtk
  pulls libwayland in immediately, so a Python caller has no other way in. Without
  it the layer surface silently degrades to an ordinary window.
- **A `Gtk.Fixed` measures its children's *transformed* bounds**, so the carousel's
  spread-out cards inflated the panel to ~1.6x its intended height. Overriding
  `do_measure` does nothing (GTK routes measurement through `GtkFixedLayout`
  instead); the stage is pinned by making it a `Gtk.Overlay` child over a
  fixed-size spacer, since overlay children are excluded from measurement.
- **`theme-pick` registers its CSS above `PRIORITY_USER`, not `PRIORITY_APPLICATION`.**
  `gen_gtk()` symlinks the active theme into `~/.config/gtk-4.0/gtk.css`, and GTK
  loads that as the *user* stylesheet at priority 800 -- which outranks the normal
  application priority (600). At 600 the GTK theme's opaque window background wins
  and the picker tints everything behind it instead of floating transparently.
- **Cover thumbnails are cached** in `~/.cache/theme-pick/<slug>.png`, rebuilt when
  the source is newer. The originals reach 13 megapixels, too slow to decode on
  every launch. Delete the directory to force a rebuild.

## Known limitations

- **Qt apps don't match on 6 themes.** Only catppuccin and gruvbox-material have
  real Kvantum themes; the rest fall back to generic dark ones. Nothing to install
  — no Kvantum theme exists for them. Closing this means hand-authoring Kvantum
  SVG themes.
- **Urgent workspaces on nord** sit at 2.46:1 contrast, because nord's red
  (`#bf616a`) is muted by design and the palette has no brighter one.
- **WezTerm is not installed**, so its scheme names are unverified live. They come
  from the same upstream source ghostty uses and match byte-for-byte.

## Adding a theme

1. Copy an existing `palettes/*.sh`, fill in the 19 tokens from the theme's
   upstream palette. (A **font** is the same shape: copy `fonts/*.sh`, then add
   the slug to `FONTS=(...)` in `bin/theme-set`. Steps 4-6 below are
   colour-only.)
2. Set the per-app names. Check availability first:
   `ghostty +list-themes | grep -i <name>`, `ls /usr/share/themes`,
   `ls /usr/share/Kvantum`, `ls /usr/share/btop/themes`.
3. Add the slug to the `THEMES=(...)` array in `bin/theme-set`.
4. Add 3-5 minimal wallpaper URLs for the slug to `SOURCES` in
   `bin/theme-fetch-wallpapers`.
5. **Make a cover image**, or `theme-pick` shows a flat accent swatch instead of
   a picture. `theme-fetch-wallpapers` does *not* create these — the existing
   ones are hand-made symlinks:

   ```sh
   cd ~/Pictures/Wallpapers/<slug> && ln -s <one-of-the-wallpapers>.png theme-<slug>.png
   ```

   `theme-set` and `wall-set` both skip any symlink pointing inside its own
   folder, so a cover never enters the random wallpaper rotation.
6. Check contrast before trusting it by eye — several mapping bugs were only
   caught by measuring. `wall-audit <slug>` for the wallpapers.
