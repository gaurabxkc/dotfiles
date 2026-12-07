# Desktop theme switcher

One command repaints the whole desktop. Eighteen themes (fifteen dark, three light),
each with a folder of matching minimal wallpapers -- one is picked at random
every time you switch.

The desktop is described by **independent axes**. The palette is one; every other
axis is a directory of profiles and a row in `AXES` inside `bin/theme-set`. Axes
compose freely -- any bar under any font under any palette -- because a profile
only ever describes *its own* dimension and never hardcodes another's values.

```sh
theme-set                  # print the current theme and every axis
theme-set --list           # list all ten, current one starred
theme-set kanagawa         # switch

# fonts -- families and sizes, the same idea one axis over
theme-set --list-fonts     # iosevka, jetbrains, plain
theme-set --font jetbrains # switch font, keep theme AND wallpaper

# bars -- waybar's modules and geometry, one axis further
theme-set --list-bars      # capsules, minimal, solid
theme-set --bar minimal    # switch bar, keep everything else
bar-pick                   # GUI carousel of drawn bar mockups

# and three more elements, all the same shape
theme-set --launcher grid  # rofi's layout      -- squared, spotlight, grid
theme-set --prompt pure    # starship's prompt  -- powerline, capsule, ribbon, ...
theme-set --panel minimal  # swaync's widgets   -- full, essentials, minimal
launcher-pick prompt-pick panel-pick   # a carousel each

theme-set nord --keep-wallpaper
theme-fetch-wallpapers     # one-time; --force to re-download
theme-pick                 # GUI carousel; ← → to browse, ↵ to apply

# wallpaper only -- palette untouched
wall-pick                  # GUI carousel over the current theme's wallpapers
wall-set --random          # or a path, or slug/name.png, or a bare filename
wall-set --list
wall-audit [--all|--json]  # mean luminance check; the collection rule is <= 70
wall-gen                   # draw the typeset wallpapers from the palettes
wall-gen rose-pine --force # one theme, redrawing what is already there
```

Themes: `ayu-mirage` `catppuccin` `catppuccin-latte` `dracula` `everforest`
`gruvbox-material` `kanagawa` `kanagawa-lotus` `matte-black` `monochrome` `nord`
`osaka-jade` `ristretto` `rose-pine` `rose-pine-dawn` `solarized-osaka`
`tokyo-night` `vesper`

Fonts: `iosevka` `jetbrains` `plain`. `desk-font` is the rofi picker for them
(`SUPER + ALT + W`); see [`desk/`](../../../desk/.config/desk/README.md).

Bars: `capsules` `minimal` `solid`.
Launchers: `squared` `spotlight` `grid`.
Prompts: `powerline` `rainbow` `tokyo` `capsule` `ribbon` `slant` (filled) --
`pure` `two-line` `rule` `bracketed` `jetpack` `context` (unfilled).
Panels: `full` `essentials` `minimal`.

Every one of those has a carousel, and every carousel is also in the desk menu
under **Style**.

| Bind | Picker | Changes |
| --- | --- | --- |
| `SUPER + W` | `theme-pick` | the palette |
| `SUPER + SHIFT + W` | `wall-pick` | the wallpaper only |
| `SUPER + ALT + W` | `desk-font` | the font profile |
| `SUPER + CTRL + B` | `bar-pick` | waybar's modules and geometry |
| `SUPER + CTRL + R` | `launcher-pick` | rofi's layout |
| `SUPER + CTRL + P` | `prompt-pick` | starship's prompt |
| `SUPER + CTRL + N` | `panel-pick` | swaync's widgets |

The palette and the wallpaper keep `W` because they are the two everything else
hangs off. Each *element* instead gets `SUPER + CTRL` and its own initial: the W
family ran out of modifiers at four, and CTRL is used as a modifier nowhere else
in `binds.lua`, so the whole family was free. Fonts stay on `SUPER + ALT + W`
because they are the odd one out -- a rofi list rather than a carousel.

## How it works

Each theme is **19 semantic colour tokens** in `palettes/<slug>.sh` — the single
source of truth. Every other config is regenerated from it on each switch, so
nothing is hand-maintained per theme.

The other axes work the same way, one row each in `AXES` at the top of
`bin/theme-set`:

```sh
#      axis      dir        STATE_KEY  default
AXES=(
    "font:fonts:FONT:iosevka"
    "bar:bars:BAR:capsules"
    "launcher:launchers:LAUNCHER:squared"
    "prompt:prompts:PROMPT:powerline"
    "panel:panels:PANEL:full"
)
```

Everything else is derived from that row -- the `--<axis>` and `--list-<axis>s`
flags, validation, the line in `state`, and the fallback when `state` predates
the axis. The available slugs are read from the profile directory, so **adding a
variant is dropping a file**; only a whole new *element* touches this table.

```
~/.config/theme/
  palettes/<slug>.sh    19 colour tokens + per-app theme names
  fonts/<slug>.sh       font families + sizes
  bars/<slug>.sh        waybar module lists + geometry
  launchers/<slug>.sh   NAME + which rofi template to render
  prompts/<slug>.sh     NAME + which starship body to render
  panels/<slug>.sh      swaync widget list + panel width
  templates/
    rofi-<slug>.rasi        one per launcher profile; colours and font are
                            substituted into whichever the profile names
    starship-<slug>.toml    one per prompt profile; the generated
                            [palettes.theme] block is appended to it
  lib/carousel.py       the coverflow engine every picker below runs on --
                        geometry, easing, layer surface, styling, input. A
                        picker supplies items and a make_card(item) factory and
                        is then ~150 lines instead of ~460
  bin/theme-set         the orchestrator
  bin/theme-pick        GTK4 coverflow picker -- the highlighted theme's cover
                        image sits large in the middle, neighbours shrink away to
                        either side; applying execs theme-set with the slug
  bin/bar-pick          the same carousel for bar profiles. A bar has no cover
                        image, so each card is DRAWN: a miniature desktop with
                        that profile's bar on it, in the palette that is active
                        right now. Nothing to screenshot, nothing to re-shoot
  bin/launcher-pick     the same, for rofi layouts. The card reads window width,
                        location, lines, columns and whether there is a prompt
                        out of the profile's own .rasi, so editing a template
                        moves its card with it
  bin/panel-pick        the same, for swaync panels: the notification centre
                        drawn at the profile's width, carrying its widgets
  bin/prompt-pick       the same, for starship prompts -- but nothing here is a
                        mockup. starship is RUN against the profile's template
                        plus the live palette block, and its real ANSI output is
                        drawn with Pango, so the card is the prompt
  bin/theme-fetch-wallpapers
  bin/wall-set          change the wallpaper only, keep the palette
  bin/wall-pick         the same carousel one level down: the wallpapers inside
                        the ACTIVE theme's folder. Bound to SUPER + SHIFT + W
  bin/wall-audit        measure mean luminance / saturation / bright% so the
                        "dark enough" rule is checked rather than eyeballed
  bin/wall-gen          DRAW wallpapers instead of downloading them: four per
                        theme (eight for rose-pine), typeset from that theme's
                        own palette. Holds the catalogue -- one line per image
  lib/mathtype.py       a LaTeX-subset math typesetter on Cairo. Parser, box
                        model, renderer; there is no TeX on this machine and
                        the art needs real fractions, radicals and limits
  lib/walldraw.py       the line diagrams -- a beam under load, Mohr's circle,
                        Euler's buckling modes. One function each, composed by
                        the same measure-and-centre rule as an equation
  lib/palette.py        read a palette / the state file without importing Gtk,
                        so wall-gen can run headless. carousel.py re-exports it
  state                 current theme + one line per axis + wallpaper
                        (gitignored, runtime only)
  generated/shell.sh    BAT_THEME + FZF_DEFAULT_OPTS, sourced by ~/.zshrc
                        (gitignored, regenerated every switch)
  generated/tmux.conf   tmux status bar + chrome, sourced by the last line of
                        ~/.config/tmux/tmux.conf (gitignored, same). Layout is
                        the tmux axis: tmuxbars/{split,mode,island,prompt}.sh,
                        switched with theme-set --tmux <slug>
```

`bin/` is symlinked into `~/.local/bin`, so the scripts live in the repo and are
still on `$PATH`. `theme-pick` is bound to `SUPER + W` in
`~/.config/hypr/modules/binds.lua`.

Wallpapers live outside the repo, one folder per theme:
`~/Pictures/Wallpapers/<slug>/*.{png,jpg,jpeg,webp}`. They arrive two ways:
`theme-fetch-wallpapers` downloads a hand-picked dark set per theme (25 for
rose-pine, the largest), and `wall-gen` **draws** four more per theme from the
palette itself -- two equations, a line diagram and one other piece, Computer
Modern on a flat `BG0` field with the result in `ACCENT`. rose-pine carries two
such sets. Generated art therefore matches its theme by
construction, the same way `tokens/colors.css` does, and a new theme gets a
starting collection with no URLs to find. `theme-set` picks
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

Plus per-app theme names: `GHOSTTY` `WEZTERM` `GTK` `KVANTUM` `BTOP` `NVIM` `BAT` `CLIAMP`,
and an optional `MODE="light"` (defaults to `"dark"` when omitted) that flips GTK/Qt
dark-mode preferences, Hyprland window shadows, `wall-gen`'s background darkening, and
`wall-audit`'s luminance check for light palettes such as `rose-pine-dawn`.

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

### Bar schema

A bar profile is waybar's *arrangement and geometry* the way a palette is
colours. It names no colour and no font: those arrive through the generated
`tokens/colors.css` and `tokens/fonts.css`, which is what lets three bars, ten
palettes and three fonts coexist without a file per combination.

```
POSITION HEIGHT SPACING        the bar itself
BAR_BACKGROUND                 transparent (floating capsules) | surface (one solid bar)
MODULES_LEFT MODULES_CENTER MODULES_RIGHT
CAPSULE_RADIUS CAPSULE_MARGIN CAPSULE_PADDING WS_BUTTON_RADIUS
```

The module names are chosen out of `waybar/modules/*.jsonc`, which stays the
full library: every file is included on every profile and an unreferenced module
is inert, so a profile only picks names. `modules/groups.jsonc` likewise keeps
defining every `group/*` whether the active bar uses it or not.

`BAR_BACKGROUND=surface` paints the waybar window itself and drops the capsule
backgrounds -- drawing both would put the same colour down twice and put the
seams back.

### Launcher schema

A launcher profile is two lines: a name and which rofi template to render.
Everything about the layout lives in the template, so the profile has nothing to
keep in step with it.

```
NAME
ROFI_TEMPLATE          a filename in templates/, e.g. "rofi-spotlight.rasi"
```

A template declares `font:`, `bg0:`, `bg1:`, `fg0:`, `accent-color:` and
`urgent-color:` in its `*` block with placeholder values; `gen_rofi` substitutes
the active palette and font into those six lines and writes the result to
`~/.local/share/rofi/themes/<theme>.rasi`. Placeholders rather than blanks, so
the template is a valid theme on its own and `rofi -dump-theme -theme <file>`
checks it before it ever reaches a switch.

### Prompt schema

```
NAME
PROMPT_TEMPLATE        a filename in templates/, e.g. "starship-pure.toml"
TMUX_SHAPE             optional; the tmux status bar's caps, so tmux matches
                       the prompt: fade | round | chevron | slant | ascii | flat
                       (default round). Colours still come from the palette.
```

`gen_starship` writes `starship.toml` as *the template, then the generated
`[palettes.theme]` block*. A template therefore names **colours only by palette
name** -- `fg:green`, `bg:surface0` -- and never a hex value, which is what lets
twelve prompts and ten palettes coexist without 120 files.

The block defines exactly these names, and they are the only legal ones:

```
crust mantle base surface0 surface1 surface2
text subtext1 subtext0 overlay0 overlay1 overlay2
red maroon peach orange yellow green teal sky
sapphire blue lavender purple pink flamingo rosewater
```

Colour is the palette's job, so what separates the twelve is **silhouette**
first and content second. Six fill a background and six do not, and that is
the division you actually see across a room:

*Filled -- these are the ones with a shape:*

| Prompt | |
| --- | --- |
| `powerline` | one unbroken bar, `` chevron joins, five colours picked for contrast |
| `rainbow` | the same bar, but a warm-to-cool sweep that then drops into two greys so it fades out instead of ending bright (after gruvbox-rainbow) |
| `tokyo` | opens on a `░▒▓` dither ramp, joins with the round `` cap instead of a chevron -- overlapping lozenges, colours descending into the background (after tokyo-night) |
| `capsule` | separate rounded lozenges, `` `` caps, floating on the wallpaper with gaps between |
| `ribbon` | a single band edge to edge across the terminal; coloured *text* on one background, not coloured blocks |
| `slant` | one bar cut on the diagonal (`` joins, ends cut to match), colours walking the palette in hue order |

*Unfilled -- these differ by where the information goes, not by shape, so
several of them do look alike until something is live:*

| Prompt | |
| --- | --- |
| `two-line` | a `╭─`/`╰─` frame |
| `pure` | path, branch, caret; nothing else |
| `rule` | split line: left is where you are, right is what you are working with, a `─` fill between them |
| `bracketed` | every segment in brackets, **no glyphs at all** -- pure ASCII |
| `jetpack` | path and caret only; git, duration and clock in a real `right_format` |
| `context` | left is ordinary; right carries ssh host, k8s, docker, AWS, nix, direnv -- and nothing when none is live |

The three ways a background gets drawn, since they are not obvious from the
starship docs:

- **a chevron or diagonal join** is a glyph printed with `fg:` the segment
  behind it and `bg:` the segment ahead -- `[](fg:blue bg:green)`
- **a capsule cap** is the same glyph with only `fg:` set, so the terminal
  background shows through the other half. Both caps must live inside *one*
  module's own `format`: split the pair across two modules and the pill breaks
  open the moment the second is inactive
- **a full-width band** is `[fill] symbol = " "` with `style = "bg:surface0"` --
  fill pads to the real terminal width, so painting its background carries the
  band to the last column, and it is re-measured on every prompt
- **a dither lead-in** is `░▒▓` (U+2591-2593) printed as foreground on no
  background at all. Block Elements, not Nerd Font glyphs, so they survive a
  font with no icon coverage

### git_status markers

The markers are a third axis, independent of both the palette and the prompt's
shape, and they live in **one** file: `templates/git-markers.toml`. A template
asks for them by putting `# @git-markers@` inside its `[git_status]` table;
`gen_starship` splices the file in when it writes `starship.toml`, and
`prompt-pick` does the same substitution when it renders a card. `bracketed`
has no placeholder -- it promises ASCII and keeps its own markers.

The set is the octicon diff family, so the marks form one vocabulary rather than
a bag of punctuation: boxed `+ - . ->` for the working tree, circled `? !` for
untracked and conflicted, arrows for the remote.

⚠ Every marker carries a **leading** space. A Nerd Font icon draws about two
cells of ink while advancing one, so three packed tight overlap into a smudge.
Leading rather than trailing, because a trailing space would collide with the
space the next module already puts in front of itself. Every template's
`git_status` format is therefore written with no leading space of its own.

⚠ **starship's own defaults are not safe here.** `ahead`, `behind`, `diverged`
and `deleted` default to U+21E1, U+21E3, U+21D5 and U+2718, and **none of the
four exists in JetBrainsMono Nerd Font** -- under the `jetbrains` and `plain`
font profiles they were being drawn by whatever fontconfig fell back to. Every
glyph in `git-markers.toml` is present in all three font profiles.

Two of them use the right-hand side of the terminal, which needs no shell
configuration: `starship init zsh` already wires `RPROMPT` with
`--terminal-width="$COLUMNS"`.

⚠ **Transient prompts are not available here.** starship implements them for
fish, PowerShell, cmd and bash-with-ble.sh only -- zsh is not on the list, so
"collapse the old prompt after running a command" cannot be had from starship.

### Panel schema

```
NAME
PANEL_POSITION         left | right | center
PANEL_WIDTH            control-center-width
NOTIFICATION_WIDTH     notification-window-width
PANEL_WIDGETS          swaync's widgets array, in order
```

`gen_panel` patches exactly those four keys into `swaync/config.json` with `jq`.
`widget-config` stays hand-owned: it holds real configuration -- script paths,
the backlight device name, the button labels -- and an entry for a widget the
active profile leaves out is simply never read, the same way waybar keeps its
full module library.

## What it themes

**Generated from the palette** (no packages needed): waybar, swaync (imports
waybar's tokens), hyprland borders/shadow, hyprlock, rofi, btop, starship,
zathura, fzf's colours, and Strata (`~/.config/strata/themes/desk.toml`,
which Strata re-reads live).

**Generated from the font profile:** `waybar/tokens/fonts.css`, ghostty's
family/style/size, GTK 2/3/4 `gtk-font-name`, xsettingsd's `Gtk/FontName`, and
the rofi theme's `font:`.

**Generated from the bar profile:** `waybar/config.jsonc` (layer, position,
height, spacing and the three module lists) and `waybar/tokens/shape.css`
(capsule margins, corner radii, padding, the workspace button radius, and
whether the bar window is painted). Both carry a generated header and are
overwritten on every run, like `tokens/colors.css` -- edit `bars/<slug>.sh`
instead.

**Generated from the launcher profile:** the rofi theme at
`~/.local/share/rofi/themes/<theme>.rasi`, rendered from `templates/<ROFI_TEMPLATE>`.

**Generated from the prompt profile:** the whole of `starship.toml` -- the
template body followed by the palette block. Edit `templates/starship-<slug>.toml`,
not `starship.toml`.

**Generated from the panel profile:** `swaync/config.json`'s `widgets`,
`control-center-width`, `notification-window-width` and `positionX`. The rest of
that file is hand-owned.

**Name-based** (needs the theme installed): GTK2/3/4, kvantum, xsettingsd,
ghostty, wezterm, nvim, bat.

**Live reload:** hyprland, waybar, swaync, GTK3, xsettingsd, ghostty, tmux
(every open session re-sources its config), Strata, wallpaper.
(swaync gets `--reload-config` as well as `--reload-css`: the stylesheet reload
alone repaints, but the widget list and the panel width only move on a config
reload.)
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
- **`ghostty/shaders` is a separate git repo** and is gitignored here. (`nvim/`
  no longer is -- it became an ordinary stow package, so a colorscheme plugin is
  an edit in *this* repo.)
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
  every launch. Delete the directory to force a rebuild. `bar-pick` has no cache
  at all -- its cards are drawn from the profile every launch, which is the whole
  reason they cannot go stale.
- **The pickers find `lib/` with `realpath(__file__)`, not `abspath`.** `bin/` is
  symlinked file-by-file into `~/.local/bin`, so under a `$PATH` invocation
  `__file__` is the symlink and `../lib` resolves to `~/.local/lib` -- which does
  not exist. `realpath` follows both hops back into the repo. The `LD_PRELOAD`
  re-exec above it still uses `abspath` deliberately: it re-execs *this* script,
  and either path reaches the same file.
- **The `LD_PRELOAD` shim cannot move into `lib/carousel.py`.** It has to beat
  the first `gi` import, and importing the library *is* that import. Every entry
  point in `bin/` carries its own copy at the top, before anything else.
- **`tokens/shape.css` must stay the LAST `@import` in `waybar/style.css`.** GTK3
  CSS has `@define-color` for colours but no length variables, so geometry cannot
  be parameterised the way colours are -- the generated file re-states the
  selectors from `widget.css` and `workspace.css` and wins on parse order alone.
  Move the import up and the bar profile silently stops applying.
- **`shape.css` overrides padding only where widget.css sets a uniform one.**
  `#custom-power`, `#custom-media`, `#distro-group` and `#tray-group` carry
  deliberately asymmetric padding tuned to their glyphs; flattening those to one
  value knocks every one of them off centre.
- **Profile field names must be unique across axes.** Every profile is sourced
  into the *same* shell, one after another, so a `TEMPLATE=` in both a launcher
  and a prompt profile would leave whichever sourced last winning for both. Hence
  `ROFI_TEMPLATE` and `PROMPT_TEMPLATE` rather than a shared `TEMPLATE`. `NAME`
  is the deliberate exception, and is stashed after each source.
- **`jq --args` has to come last.** Everything after it is a positional string --
  including the filter and the filename if it comes first. jq then reads an empty
  stdin and cheerfully writes an empty file, which is exactly what it did to
  `swaync/config.json` the first time `gen_panel` ran.
- **`atomic_write` chmods to 644 before the `mv`.** `mktemp` creates 0600, and
  `mv` preserves it, so every generated file drifted to owner-only the first time
  it was regenerated and showed up in `git status` as a mode change.
- **`prompt-pick` runs starship with `STARSHIP_SHELL=` empty.** With a shell
  named, starship wraps every escape in that shell's zero-width markers (`%{ %}`
  for zsh) which would have to be stripped back out. It also has to set `PWD`:
  starship reads `$PWD` in preference to `getcwd()`, so `cwd=` alone leaves it
  rendering the directory the picker was launched from.
- **`launcher-pick` parses the `.rasi` rather than duplicating its numbers.** The
  card's window width, location, line and column counts come out of the template
  itself, so a template edit moves its card and there is nothing to keep in sync.
  The parser is deliberately shallow -- no media queries, no inheritance -- and
  every reader has a fallback.
- **An unknown slug in `state` falls back; an unknown slug on the command line
  errors.** `state` is gitignored runtime data, so deleting or renaming a profile
  used to brick every `theme-set` run until somebody hand-edited it. A slug that
  came out of `state` now warns and drops to the axis default. A slug typed after
  `--<axis>` is still a hard error -- that is a typo, and guessing is worse.
- **Anything that writes `state` must preserve keys it does not own.** `wall-set`
  used to re-emit a known list (THEME, FONT, WALLPAPER), which silently dropped
  `BAR=` -- setting a wallpaper reset the bar to the default on the next switch.
  It now copies every other line through verbatim and rewrites only `WALLPAPER=`,
  so a new axis costs nothing there.

## Known limitations

- **Qt apps don't match on 8 themes.** Only catppuccin and gruvbox-material have
  real Kvantum themes; the rest fall back to generic dark ones. Nothing to install
  — no Kvantum theme exists for them. Closing this means hand-authoring Kvantum
  SVG themes.
- **Urgent workspaces on nord** sit at 2.46:1 contrast, because nord's red
  (`#bf616a`) is muted by design and the palette has no brighter one.
- **WezTerm is not installed**, so its scheme names are unverified live. Eight
  come from the same upstream source ghostty uses and match byte-for-byte; Osaka
  Jade and Monochrome have no upstream entry at all and are defined by hand in
  `wezterm.lua`.
- **Brave's theme rides an upstream policy decision.** `gen_brave` writes an
  unpacked extension and `brave-flags.conf` loads it with `--load-extension`.
  Chrome 137 removed that flag in Chrome-*branded* builds; Brave was explicitly
  excluded and it is verified on Brave 151, but that could change. Fallback is
  Brave's Appearance -> "Use GTK theme", which is approximate.
- **The official Spotify client is not themed, deliberately.** It stays on the
  Marketplace theme, which is worth more than a matching one. A `gen_spicetify`
  existed briefly and was removed -- switching `current_theme` away from
  `marketplace` was the price and it is not worth paying. The TUI client is
  themed, because it costs nothing.
- **`spotify-player`'s binary is not installed** -- only its config dir is. Its
  `theme.toml` is generated anyway, on the wezterm precedent, so a reinstall
  lands matched. Unverified live for the same reason wezterm is.
- **osaka-jade borrows everforest's GTK theme** (`Everforest-Green-Dark`), the
  nearest installed dark green. It is the only palette whose GTK apps are a
  deliberate approximation rather than a match; its terminals are exact,
  because the collection ships those itself
  (`ghostty/.config/ghostty/themes/osaka-jade`).
- **monochrome's GTK4 apps fall back to libadwaita.** `Adwaita-dark` is the only
  installed theme that is genuinely neutral grey, and it ships no `gtk-4.0`
  directory -- so `gen_gtk` warns and removes the symlinks, and GTK4 apps use
  libadwaita's own dark. That is also neutral grey, so the result still matches;
  it is a fallback, not a mismatch. Closing it means installing a grey GTK4
  theme (Graphite, Colloid) and adding it to the package manifests. Its
  terminals are exact, like osaka-jade's, because the collection ships them
  (`ghostty/.config/ghostty/themes/monochrome`).

## Adding a theme

> Adding a **bar**, **font**, **launcher**, **prompt** or **panel** is not this
> checklist -- it is one file (two for a launcher or a prompt, since those carry
> a template alongside the profile). Copy an existing profile, change the values,
> done: the slug list is read from the directory, so nothing in `bin/theme-set`
> changes and there is no cover image to make. Everything below is colour-only.
>
> Adding a whole new **element** is one `AXES` row, one profile directory and one
> `gen_` function in the run list -- plus a picker, which starts as a copy of
> `bin/launcher-pick` with a different `make_draw`.

1. Copy an existing `palettes/*.sh`, fill in the 19 tokens from the theme's
   upstream palette.
2. Set the per-app names. Check availability first:
   `ghostty +list-themes | grep -i <name>`, `ls /usr/share/themes`,
   `ls /usr/share/Kvantum`, `ls /usr/share/btop/themes`.
3. Add the slug to the `THEMES=(...)` array in `bin/theme-set`. (Palettes are
   the one axis still listed explicitly, because steps 2 and 4-6 mean a palette
   file alone is not enough to make a working theme.)
4. Add 3-5 minimal wallpaper URLs for the slug to `SOURCES` in
   `bin/theme-fetch-wallpapers`, **and/or** a `CATALOGUE` entry in `bin/wall-gen`
   so the theme draws its own. `monochrome` is the one theme with no `SOURCES`
   entry at all: every hand-picked wallpaper upstream carries hue, which is the
   one thing that palette does not have, so its whole folder is drawn.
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
