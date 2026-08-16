# 05 — Notifications and the control centre

SwayNC (`swaync`) does two jobs:

1. **Notification daemon** — the popups that appear when an app has something to
   tell you. Without it running, notifications don't just look wrong, they don't
   exist: apps calling `notify-send` get an error.
2. **Control centre** — a slide-out panel with your notification history, quick
   toggles, media controls and sliders.

There is also a `swaync/README.md` in that directory, but it's the upstream
project README — it doesn't describe this setup, and it lists dependencies
(grimblast, wl-screenrec) that aren't what the config actually uses. Use this
chapter.

---

## Opening it

| How | Action |
|---|---|
| Click the **bell icon** in Waybar (right side, near the tray) | Toggle the panel |
| **Right-click** the bell | Toggle Do Not Disturb |
| `swaync-client -t -sw` | Toggle the panel from a terminal |
| `swaync-client -d -sw` | Toggle DND from a terminal |

There is no keyboard shortcut bound for it. If you want one, add to
`hypr/modules/binds.lua`:

```lua
hl.bind("SUPER + A", hl.dsp.exec_cmd("swaync-client -t -sw"))
```

---

## What's in the panel

Top to bottom, from the `widgets` array in `config.json`:

```
┌──────────────────────────────────┐
│ Notification Center   [Clear All]│   title
│ Do Not Disturb            [  ○]  │   dnd
├──────────────────────────────────┤
│  󰖩     󰂯     󰀝     󰛨            │   buttons-grid#toggles
├──────────────────────────────────┤
│  [art]  Track — Artist   ⏮ ⏯ ⏭  │   mpris
│  󰕾  ────────●──────              │   volume
│  󰃠  ──────●────────              │   backlight
├──────────────────────────────────┤
│                     󰹑        󰪚  │   buttons-grid#utils
├──────────────────────────────────┤
│  notification history…           │   notifications
└──────────────────────────────────┘
```

### Quick toggles (`buttons-grid#toggles`)

Four toggle buttons, each with a `command` that acts and an `update-command` that
reports current state — that's how SwayNC knows whether to draw the button as on
or off.

| Icon | Toggles | Script |
|---|---|---|
| `󰖩` | Wi-Fi | `sway/scripts/wifi-toggle.sh` |
| `󰂯` | Bluetooth | `sway/scripts/bluetooth-toggle.sh` |
| `󰀝` | Airplane mode | `sway/scripts/airplane-toggle.sh` |
| Icon | Toggles | Script |
|---|---|---|
| `󰛨` | Night light | `hypr/scripts/nightlight.sh` |

⚠ **The first three live under `sway/scripts/`, but they run in the Hyprland
session too.** The directory name is misleading — they were written for the Sway
session and SwayNC is shared between both. They're not Sway-specific in any way.

What each does:

- **wifi-toggle.sh** — `nmcli radio wifi on|off`; `status` prints `true`/`false`.
- **bluetooth-toggle.sh** — `rfkill block|unblock bluetooth`. Note the polarity
  flip: *blocked* means the toggle reports `false`.
- **airplane-toggle.sh** — `rfkill block all` / `unblock all`, detected with
  `rfkill list | grep -q 'Soft blocked: yes'`.
- **nightlight.sh** — the same script `SUPER + SHIFT + N` runs, called with the
  `swaync` subcommand (which prints `true`/`false` rather than `on`/`off`).

> There used to be a second, incompatible night-light script under
> `sway/scripts/` wired to this button, so the panel and the keyboard shortcut
> disagreed about the current state. It's been deleted and both now share one
> implementation.
> → [15-gotchas](15-gotchas-and-known-issues.md#two-night-lights-that-disagreed)

### Media, volume, backlight

```jsonc
"mpris":     { "show-album-art": "always", "autohide": true, "loop-carousel": true },
"volume":    { "label": "󰕾 ", "show-per-app": true },
"backlight": { "label": "󰃠 ", "device": "intel_backlight" }
```

`autohide` hides the media widget when nothing is playing. `loop-carousel` lets
you cycle between players if more than one is active. `show-per-app` on volume
gives each application its own slider, not just the master.

### Utility buttons (`buttons-grid#utils`)

Each dismisses the panel first (`swaync-client -cp`), waits 0.3 s for the
animation, then acts.

| Icon | Does | Command |
|---|---|---|
| `` | Region screenshot → clipboard | `grim -g "$(slurp)" - \| wl-copy` |
| `󰹑` | Screen record (start/stop) | `hypr/scripts/screenrecord.sh toggle` |
| `` | Colour picker | `hyprpicker -a` |
| `󰪚` | Calculator | `galculator` |

The record button is a **toggle**: click once to start, again to stop.
Recordings land in `~/Videos/recording_<timestamp>.mp4`.

⚠ **It needs `wf-recorder`, which isn't installed yet** — `sudo pacman -S
wf-recorder`. Until then the button tells you so in a notification rather than
doing nothing.

> This was a literal upstream placeholder (`path/to/your/record.sh`) that
> silently failed. The replacement stops `wf-recorder` with SIGINT rather than
> SIGTERM, because only SIGINT makes it finalise the container — SIGTERM leaves
> an unplayable file.

---

## Behaviour settings

```jsonc
"layer": "overlay",              // popups float above everything
"control-center-layer": "top",   // the panel sits below fullscreen windows
"positionX": "right", "positionY": "top",
"control-center-width": 360,
"notification-window-width": 380,
"transition-time": 200,
"notification-grouping": true,   // several from one app collapse into a stack
"relative-timestamps": true,     // "3 minutes ago" rather than a clock time
"hide-on-clear": false,          // panel stays open after Clear All
"hide-on-action": true,          // panel closes when you click a notification action
"keyboard-shortcuts": true,

"timeout": 10,                   // normal notifications: 10 seconds
"timeout-low": 5,                // low priority: 5 seconds
"timeout-critical": 0            // critical: never auto-dismiss
```

`timeout-critical: 0` is important — critical notifications (low battery, failed
backups) stay until you dismiss them by hand.

### No notifications are filtered

```jsonc
"notification-visibility": {}
```

This is empty, meaning nothing is muted, hidden or force-shown. Every application
that sends a notification gets one displayed.

To silence a noisy app, add a rule:

```jsonc
"notification-visibility": {
  "spotify-mute": {
    "state": "muted",
    "app-name": "Spotify"
  }
}
```

`state` can be `enabled`, `muted` (goes to history, no popup), `transient`
(popup, not stored) or `ignored` (dropped entirely). Match on `app-name`,
`summary`, `body` or `urgency`.

### Testing

```sh
notify-send "Hello" "This is the body"
notify-send -u critical "Critical" "This one won't auto-dismiss"
notify-send -u low "Low" "Gone in 5 seconds"
```

---

## Styling

SwayNC is themed **for free**. It has no step in the theme switcher at all — it
simply imports Waybar's generated colours.

```
theme-set  ──writes──►  waybar/tokens/colors.css
                              │
                              │  @import url("../../waybar/tokens/colors.css")
                              ▼
                    swaync/tokens/variables.css
                              │  remaps to CSS custom properties,
                              │  adding transparency, radii, timings
                              ▼
             title-dnd.css  button-grid.css  slider.css
             mpris.css      notification.css
                              │
                              ▼
                        swaync/style.css
```

That's a **two-hop** system, and it's worth understanding the split:

**Hop 1** — Waybar's `colors.css` provides flat GTK named colours
(`@surface_container`, `@primary`, `@error`).

**Hop 2** — `variables.css` turns them into CSS custom properties, adding the
things a notification panel needs that a bar doesn't: transparency, corner radii,
transition timings, icon sizes.

```css
@import url("../../waybar/tokens/colors.css");

* {
  --bg-panel:      alpha(@surface_container, 0.92);
  --bg-widget:     alpha(@surface_container_high, 0.85);
  --accent:        @primary;
  --border-subtle: alpha(@outline_variant, 0.4);
  --text-primary:  @on_surface;

  --radius-panel: 20px;  --radius-widget: 12px;
  --radius-tile:  12px;  --radius-btn:    10px;

  --t-fast: 150ms ease;  --t-mid: 220ms ease;

  --notification-icon-size:    48px;
  --mpris-album-art-icon-size: 64px;
}
```

Those last three replace JSON options that SwayNC deprecated — which is why
`config.json` no longer sets any `*-icon-size` keys.

### Component files

| File | Lines | Owns |
|---|---|---|
| `variables.css` | 50 | All the tokens above |
| `title-dnd.css` | 63 | Header row and the DND switch |
| `button-grid.css` | 42 | Both button grids |
| `slider.css` | 49 | Volume and backlight sliders |
| `mpris.css` | 41 | Media widget and album art |
| `notification.css` | 158 | Notification rows, the `.critical` treatment, the `slideInRight` entrance animation |

`style.css` itself holds only the imports, a global reset, `font-size: 16px`, the
transparent background, and the `.control-center` panel shell.

### Editing

| Goal | Edit |
|---|---|
| Colours | ⚠ Not here — `theme/palettes/<slug>.sh`, then `theme-set <slug>` |
| Panel transparency | `--bg-panel` alpha in `tokens/variables.css` |
| Corner roundness | `--radius-*` in `tokens/variables.css` |
| Animation speed | `--t-fast` / `--t-mid`, or `transition-time` in `config.json` |
| Font size | `style.css` line 11 |
| A specific component | its own file in `tokens/` |

Reload CSS without restarting:

```sh
swaync-client --reload-css      # style only
swaync-client --reload-config   # config.json
killall swaync && swaync &      # everything, if the above doesn't take
```

Because `theme-set` already runs `swaync-client --reload-css` at the end of every
switch, colours update live when you change themes.

> The header of `tokens/variables.css` used to credit *matugen* and a
> wallpaper-derived `source_color #25738b` — a previous setup. It now correctly
> names `theme-set` and the palette. `colors.css` still emits a `source_color`
> token, a leftover kept for compatibility and set to the palette's accent.

---

**Next:** [06-theme-system.md](06-theme-system.md) — the colour system that
drives all of this.
