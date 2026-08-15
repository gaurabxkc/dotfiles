# Waybar

### Full Dekstop
<img width="2880" height="1800" alt="full_desktop_waybar" src="https://github.com/user-attachments/assets/c9ee976f-83c0-4dfd-95c5-a5d0de4bc33c" />

### Showcase
https://github.com/user-attachments/assets/150b7b3d-9b5d-4a0f-a7a4-47977d99e9e5

---

## Structure

```
waybar/
├── config.jsonc                     # Entry point, loads all modules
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
│   ├── utils.jsonc                  # Idle inhibitor, nightlight, power
│   └── workspace.jsonc
└── tokens/                          # CSS variables
    ├── colors.css                   # ← edit colors here
    ├── batt-clock.css
    ├── slider.css
    ├── state.css
    ├── widget.css
    └── workspace.css
```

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
| Idle Inhibitor | Click | Toggle screen blanking |
| Nightlight | Click | Toggle 4500K warm tint (also `SUPER + N`) |
| Power | Click | rofi menu: lock / log out / suspend / reboot / shut down |

Power profiles are deliberately absent: `power-profiles-daemon` is not installed
on this system, and the module only ever produced a dbus error.

Media uses a custom module over `playerctl`, not waybar's built-in `mpris`. A
browser stays registered as an MPRIS player long after playback ends, reporting
`Stopped` with no metadata — `mpris` renders an empty label, waybar does not hide
it, and the capsule paints around nothing. `mpris` also sets no status CSS class
here, so the styling cannot be scoped to `.playing` / `.paused` instead. A custom
module hides on empty output and sets its own class.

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
| [gammastep](https://gitlab.freedesktop.org/chinstrap/gammastep) | Nightlight tint |
| [rofi](https://github.com/davatorium/rofi) | Power menu |
| [hyprlock](https://github.com/hyprwm/hyprlock) | Lock action in the power menu |

---

## Install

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
