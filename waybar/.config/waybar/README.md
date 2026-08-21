# Waybar

### Full Dekstop
<img width="2880" height="1800" alt="full_desktop_waybar" src="https://github.com/user-attachments/assets/c9ee976f-83c0-4dfd-95c5-a5d0de4bc33c" />

### Showcase
https://github.com/user-attachments/assets/150b7b3d-9b5d-4a0f-a7a4-47977d99e9e5

---

## Structure

```
waybar/
├── config.jsonc                     # ← GENERATED; edit theme/bars/ instead
├── style.css                        # Main stylesheet
├── modules/                         # Each module in its own file
│   ├── audio.jsonc
│   ├── battery.jsonc
│   ├── brightness.jsonc             # Backlight icon + slider drawer
│   ├── clock.jsonc
│   ├── connections.jsonc            # Network & Bluetooth
│   ├── distro.jsonc                 # ← Applications embedded
│   ├── groups.jsonc                 # Drawer grouping
│   ├── media.jsonc                  # Now-playing (hypr/scripts/waybar-media.sh)
│   ├── storage.jsonc
│   ├── system.jsonc                 # CPU, RAM, temperature
│   ├── tray-notif.jsonc             # Tray + SwayNC
│   ├── utils.jsonc                  # Power
│   ├── workspace.jsonc
│   └── workspace-sway.jsonc         # sway/workspaces, for the sway session
├── config-sway.jsonc                # bar entry point for the sway session
└── tokens/                          # CSS variables
    ├── colors.css                   # ← GENERATED; edit theme/palettes/ instead
    ├── fonts.css                    # ← GENERATED; edit theme/fonts/ instead
    ├── shape.css                    # ← GENERATED; edit theme/bars/ instead
    ├── batt-clock.css
    ├── slider.css
    ├── state.css
    ├── widget.css
    └── workspace.css
```

## What is generated

`config.jsonc` and three of the token files are written by `theme-set` and
overwritten on every switch — a hand edit to any of them is lost. They come from
three independent axes in [`theme/`](../../../theme/.config/theme/README.md):

| File | Source | Carries |
| --- | --- | --- |
| `config.jsonc` | `theme/bars/<slug>.sh` | position, height, spacing, module lists |
| `tokens/shape.css` | `theme/bars/<slug>.sh` | capsule margins, radii, padding, bar background |
| `tokens/colors.css` | `theme/palettes/<slug>.sh` | every colour |
| `tokens/fonts.css` | `theme/fonts/<slug>.sh` | the three-tier glyph stack + size |

`modules/*.jsonc` is the **library**, not a per-bar choice: every file is
included whatever the active bar is, and a module nothing references is inert.
A bar profile only picks names out of it, so adding a module means editing these
files, while rearranging one means editing a bar profile.

`shape.css` is imported **last** by `style.css` and overrides the geometry in
`widget.css` / `workspace.css` rather than parameterising it — GTK3 CSS has no
length variables, so parse order is the only mechanism available. Those two
files keep their values as the defaults they already were.

---

## Modules

| Module | Interaction | Action |
| --- | --- | --- |
| Network | Left click | Show `nm-applet` in tray|
| | Right click | Hide `nm-applet` in tray|
| | Scroll up | Enable Wi-Fi |
| | Scroll down | Disable Wi-Fi |
| Bluetooth | Left click | Open `blueman-manager` |
| | Right click | Toggle power on/off |
| SwayNC | Left click | Open/close panel |
| | Right click | Toggle Do Not Disturb |
| Media | Left click | Play / pause |
| | Right click | Next track |
| | Middle click | Previous track |
| Brightness | Click | Open the slider drawer |
| | Scroll | Adjust by 5% |
| Power | Click | rofi menu: lock / log out / suspend / reboot / shut down |

Power profiles are deliberately absent: `power-profiles-daemon` is not installed
on this system, and the module only ever produced a dbus error.

The idle inhibitor and nightlight toggles were removed from the bar. Nightlight
still works via `SUPER + N`, which calls `~/.config/hypr/scripts/nightlight.sh`
directly.

Media uses a custom module over `playerctl`, not waybar's built-in `mpris`. A
browser stays registered as an MPRIS player long after playback ends, reporting
`Stopped` with no metadata — `mpris` renders an empty label, waybar does not hide
it, and the capsule paints around nothing. `mpris` also sets no status CSS class
here, so the styling cannot be scoped to `.playing` / `.paused` instead. A custom
module hides on empty output and sets its own class.

The capsule ends in a three-column equaliser that drifts while a track plays and
flattens to `▁▁▁` when it is paused. Waybar's shortest `interval` is one second,
far too coarse to animate, so `media.jsonc` sets **no interval** — waybar keeps
the script running and repaints on every line it prints, and the script paces
its own frames at ~5.5 fps.

The bars are tuned for calm: no frame ever moves a column more than one block,
and the three columns travel at different speeds so they don't collapse into one
pulsing slab. `FRAME_SECS` at the top of the script is the pace knob; the `BAR*`
arrays are the shape. `playerctl` is still only called about once a second;
the frames in between are a single `printf` of a string assembled at poll time,
which keeps the whole thing under 1% of a core. With no player running the loop
stops animating altogether.

---

## Typography

`style.css` sets a three-family stack on `*`, and every glyph in the bar has
exactly one home:

| Family | Serves | Count |
| --- | --- | --- |
| `Geist` | latin text, and `…` | — |
| `Symbols Nerd Font` | every icon glyph | 86 |
| `Iosevka Nerd Font Propo` | `▁▂▃▄▅▆▇`, the media equaliser | 7 |

Geist has neither the icons nor the block elements, and Symbols Nerd Font has no
block elements, so **dropping either fallback leaves visible tofu**. Order
matters too: Iosevka is itself Nerd-patched and would serve the icons at
monospace metrics if it came first.

`font-size: 10pt` is declared rather than inherited. With no size anywhere in
this config the bar silently took the GTK default (`gtk-3.0/settings.ini`), so
changing the desktop font resized the bar. Modules still bump their numbers to
11pt with `<span size='11pt'>` Pango markup.

**Separate an icon from its value with `\u2002` (EN space), not a plain space.**
A proportional face has a much narrower space than the monospace this bar was
originally built against, and an ASCII space leaves the icon touching its
number. Every `format` string in `modules/*.jsonc` uses the JSON escape, and
`waybar-media.sh` uses `GAP` for the same reason. Word spaces inside a track
title stay ordinary spaces. `letter-spacing` is *not* the fix — GTK3 does honour
it, but it spaces every character, so the digits separate long before the icon
gap closes.

---

## Colors

`tokens/colors.css` is **generated** — `theme-set <theme>` rewrites it, so hand
edits are lost on the next theme switch. Change colors by editing the palette in
`.config/theme/palettes/<theme>.sh`, or the `gen_waybar()` heredoc in
`.config/theme/bin/theme-set` if you need a new token.

`state.css` styles alerts from `@success` / `@warning` / `@error`, which are
generated per theme. Keep it that way: hardcoded hex there means seven of the
eight themes show the wrong alert color.

The app-launcher colors in `widget.css` are intentionally *not* themed — Spotify
green and Brave orange are brand identity, and recoloring them per theme makes
the row harder to scan.

---

## Dependencies

| Package | Purpose |
| --- | --- |
| [Waybar](https://github.com/Alexays/Waybar) | Status bar |
| [SwayNC](https://github.com/ErikReider/SwayNotificationCenter) | Notification center |
| [nm-applet](https://wiki.archlinux.org/title/NetworkManager) | Network manager |
| [blueman](https://wiki.archlinux.org/title/Blueman) | Bluetooth manager |
| [pipewire](https://wiki.archlinux.org/title/PipeWire) / [pulseaudio](https://wiki.archlinux.org/title/PulseAudio) | Audio |
| [playerctl](https://github.com/altdesktop/playerctl) | Media module transport controls |
| [brightnessctl](https://github.com/Hummer12007/brightnessctl) | Backlight scroll steps |
| [gammastep](https://gitlab.freedesktop.org/chinstrap/gammastep) | Nightlight tint (`SUPER + N` keybind) |
| [rofi](https://github.com/davatorium/rofi) | Power menu |
| [hyprlock](https://github.com/hyprwm/hyprlock) | Lock action in the power menu |

---

## Install

This bar is now part of the `~/.config` repo and is installed with it; the
upstream clone below is kept only as a credit to where it started.

```bash
git clone https://github.com/haikal-hakim/athena.git
cd athena
cp -r .config/waybar ~/.config/waybar
```
---

## Acknowledgments
* **[Waybar](https://github.com/Alexays/Waybar)** - Created by **Alexays**. Huge thanks for this amazing and highly customizable status bar.
* All the contributors who have made Waybar what it is today.
* I personally customized this configuration to fit the **Athena** desktop.

---
Developed by Muhammad Haikal Hakim.
