# Desktop theme switcher

One command repaints the whole desktop. Eight themes, each with a matching wallpaper.

```sh
theme-set                  # print current theme
theme-set --list           # list all 8, current one starred
theme-set kanagawa         # switch
theme-fetch-wallpapers     # one-time; --force to re-download
```

Themes: `catppuccin` `dracula` `everforest` `gruvbox-material` `kanagawa` `nord`
`rose-pine` `tokyo-night`

## How it works

Each theme is **19 semantic colour tokens** in `palettes/<slug>.sh` — the single
source of truth. Every other config is regenerated from it on each switch, so
nothing is hand-maintained per theme.

```
~/.config/theme/
  palettes/<slug>.sh    19 colour tokens + per-app theme names
  templates/rofi.rasi   pristine rofi template (colours substituted in)
  bin/theme-set         the orchestrator
  bin/theme-fetch-wallpapers
  state                 current theme (gitignored, runtime only)
```

`bin/` is symlinked into `~/.local/bin`, so the scripts live in the repo and are
still on `$PATH`.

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

Plus per-app theme names: `GHOSTTY` `WEZTERM` `GTK` `KVANTUM` `BTOP` `NVIM`.
`BTOP="__generate__"` means generate the theme file from the palette instead of
pointing at a bundled one. `KVANTUM="__fallback__:KvArcDark"` means no dedicated
Kvantum theme exists, so use a generic one and warn.

## What it themes

**Generated from the palette** (no packages needed): waybar, swaync (imports
waybar's tokens), hyprland borders/shadow, hyprlock, rofi, btop, starship.

**Name-based** (needs the theme installed): GTK3/4, kvantum, xsettingsd, ghostty,
wezterm, nvim.

**Live reload:** hyprland, waybar, swaync, GTK3, ghostty, wallpaper.
**Next launch only:** rofi, btop, Qt apps, nvim, hyprlock.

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
- **`~/.config/hyprlock/colors.conf` is dead code.** The active layout is
  `layouts/layout-dashboard.conf`, which defines its palette inline.
- **Waybar's window is transparent**, so `surface_container` is the only backdrop
  behind module text. Contrast was measured with WCAG across all 8 themes; body
  text is 7.26:1–12.50:1. Don't map it to a lighter shade without re-checking.
- **`~/.config/nvim` and `ghostty/shaders` are separate git repos** and are
  gitignored here.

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
   upstream palette.
2. Set the per-app names. Check availability first:
   `ghostty +list-themes | grep -i <name>`, `ls /usr/share/themes`,
   `ls /usr/share/Kvantum`, `ls /usr/share/btop/themes`.
3. Add the slug to the `THEMES=(...)` array in `bin/theme-set`.
4. Add a wallpaper URL to `bin/theme-fetch-wallpapers`.
5. Check contrast before trusting it by eye — several mapping bugs were only
   caught by measuring.
