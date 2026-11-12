# 21: Quickshell parity checklist

What the waybar + swaync + rofi desktop does today, read out of the live
configs on 2026-11-11. The Quickshell shell is finished when every row here is
ticked **by a live test**, not by reading the QML.

Restore point: tag `pre-quickshell`. Roll back with
`git checkout pre-quickshell -- . && theme-set --bar cockpit`.

Rules for the migration:

- One component per stage. A stage ends when its predecessor is switched off.
- No runtime switch between shells (see [19](19-quickshell.md) for why).
- Geometry comes from `theme/bars/*.sh` and the font profile, the same source
  waybar uses, so the two cannot drift.
- Extras wait until the stage they belong to is at parity.

## Stage gates

Each stage passes all four before the next starts.

| Gate | How it is checked |
|---|---|
| Looks the same | `grim` capture of waybar and Quickshell in each state (idle, hover, drawer open, media playing, charging, tablet mode), compared with ImageMagick |
| Not slow or glitchy | Survives suspend/resume, `theme-set`, hot reload, tablet fold, player start/stop. Idle CPU and RSS measured against waybar |
| Nothing missing | Every row below ticked live |
| As easy to use | Every keybind, `theme-set`, `desk-menu` and `desk-*` command behaves as before |

## Stage 3: cockpit bar

**Live since 2026-11-11.** `quickshell.service` is enabled and
`waybar.service` is disabled. To go back:

```sh
systemctl --user disable --now quickshell.service
systemctl --user enable --now waybar.service
```

How it was checked: the bar ran on the bottom edge (`QS_PREVIEW=1 qs -c shell`)
under a live waybar, both over a flat black strip, and each capsule's box and
ink were measured out of `grim` captures. Every capsule came out within one
physical pixel (0.83px logical) of waybar's, at rest, with each drawer open,
with the clock and battery toggled, and with the idle inhibitor on.

`[x]` checked live against waybar. `[~]` checked in part. `[ ]` not exercised
yet, because the state did not come up: no tablet fold, no failed unit, nothing
recording, no player after the art path changed.

Still open on the rows marked `[x]`: scroll on brightness, volume and Wi-Fi;
dragging a slider; the logo, pavucontrol, desk-wifi and blueman clicks; tray
menus; the bell's clicks; the charging and plugged battery faces; the special
workspace pill. All are wired, none was driven.

Known differences, all deliberate or outside the bar:

- When a player quits, waybar keeps showing the last album cover. This bar
  drops it and leaves the same empty 15px pill waybar shows before anything
  has played.
- Tray icons are ordered by id, so the order survives a restart. waybar took
  whichever applet answered first.
- Memory: about 224 MB against waybar's 41 MB plus 19 MB of helper scripts.
  Idle CPU is lower, about 0.3% against 0.8%, because the eleven workspace
  scripts and the 2-second art poll are gone.
- The on-screen keyboard handle is still its own waybar instance
  (`osk-handle.jsonc`), started by `desk-osk` in tablet mode.
- `waybar-special-fullscreen.lua` is still loaded. With waybar stopped its
  signal goes nowhere; it comes out when this stage is accepted.

Bar: top, 32px, spacing 2, bottom margin 2, transparent background, capsule
radius 10, margin `2px 3px`, padding `3px 9px`. Font Geist 9pt weight 500,
numbers 10pt, icons from Symbols Nerd Font.

### Left

| | Module | Shows | Click / scroll |
|---|---|---|---|
| [x] | `custom/logo` | Arch mark, red on hover | click: `powermenu.sh` |
| [x] | `group/workspaces` | pills 1 to 10 plus special, from `waybar-workspace.sh`: empty, occupied, active, special, special-stashed; app icons | click: focus that workspace |

### Centre

| | Module | Shows | Click / scroll |
|---|---|---|---|
| [~] | `image#art` | round album art, 17px, collapses when empty | click: play-pause |
| [~] | `mpris` | `{dynamic}` text, hard-truncated so the clock stays centred | click: play-pause, right: next, middle: previous; tooltip: player, status, title, artist, album |
| [x] | `clock` | `HH.MM`, click toggles to `DD Month YYYY` | tooltip: month calendar |

### Right

| | Module | Shows | Click / scroll |
|---|---|---|---|
| [ ] | `custom/touch-float` | tablet mode only | click: `desk-touch-window float` |
| [ ] | `custom/touch-close` | tablet mode only, red on hover | click: `desk-touch-window close` |
| [ ] | `custom/osk` | tablet mode only | click: `desk-osk toggle` |
| [ ] | `privacy` | only while mic or screen is captured | tooltip lists the apps |
| [x] | `idle_inhibitor` | on/off icon | click toggles; tooltip "Idle inhibited" / "Idle normal" |
| [ ] | `systemd-failed-units` | only when a unit has failed, count in red | |
| [x] | `custom/doctor` | only on drift, from `desk-doctor-status` (every 300s) | click: `desk-menu system doctor` |
| [x] | `group/sysmon` | CPU on the face; drawer: memory, temperature, disk. Warning and critical colours | hover opens the drawer |
| [x] | `group/brightness` | icon; drawer: slider | scroll: `brightness.sh up/down`; slider must not rewrite hardware brightness on its own |
| [x] | `group/audio` | volume icon (muted, headphone variants); drawer: slider, mic state | click: `pavucontrol`; tooltip "Output: N%" |
| [x] | `group/connections` | Wi-Fi strength or ethernet; drawer: bluetooth | click: `desk-wifi`; scroll: radio on/off; bluetooth click: `blueman-manager`, right: `rfkill toggle bluetooth`; tooltips with SSID, signal, frequency, rates, connected devices and battery |
| [x] | `battery` | icon + percent, charging and plugged variants, warning 30, critical 15 | click toggles time remaining; tooltip: time, watts, health, cycles |
| [x] | `group/tray-group` | bell with notification / DND / inhibited states; drawer: system tray (16px icons) | click: toggle panel, right: toggle DND |

### Bar behaviour

| | Behaviour |
|---|---|
| [x] | Hover lift on every capsule; drawers slide open right to left (500 to 650 ms) |
| [ ] | Hides on fullscreen in a special workspace (`waybar-special-fullscreen.lua` today) |
| [x] | Recolours on `theme-set` without a restart |
| [ ] | Follows `theme-set --bar` and `--font` |
| [x] | Restarts by itself after a crash (waybar.service has `Restart=on-failure`) |
| [ ] | `bar-pick` preview card still matches the real bar |

## Stage 4: notifications, control centre, OSD

**Live since 2026-11-12.** Quickshell owns `org.freedesktop.Notifications`;
`swaync.service` is masked and a user D-Bus file
(`quickshell/.local/share/dbus-1/services/`) sends activation to
`quickshell.service`. To go back: `systemctl --user unmask swaync.service`,
delete `~/.local/share/dbus-1/services/org.freedesktop.Notifications.service`,
restart the shell.

Checked against captures of swaync: toasts and the panel within one or two
pixels in box size and text position. Tested live: SUPER+A and the bell open
and close the panel, click outside and Escape close it, right-click on the
bell and the DnD switch toggle Do Not Disturb (toasts held, critical still
shown), an action button reaches the sender, osd.sh's tagged toasts update in
place.

Deliberate changes from swaync (the user asked for improvements over a copy):
icons in osd.sh's volume and mic toasts (they were empty strings, drawn as a
dot), real icons on the two blank utility buttons, toggles that show their
state (swaync never lit them), and the panel's per-app volume list. swaync's
history of the day does not carry over.

Panel: right edge, 360px wide, 8px margins; toasts 380px, timeout 10s
(low 5s, critical never), grouping on.

| | Piece | Today |
|---|---|---|
| [x] | Toasts | actions, images, progress hints, critical stays |
| [x] | Panel toggle | `SUPER + A`, bell click |
| [x] | Title row | "Notification Center" + Clear All |
| [x] | Do Not Disturb | toggle, reflected on the bell |
| [x] | Toggles | Wi-Fi, Bluetooth, airplane, night light |
| [ ] | Media | album art, controls, hides when idle, cycles players |
| [x] | Volume | slider plus per-app volumes |
| [x] | Brightness | slider on `intel_backlight` |
| [x] | Utilities | area screenshot, screen record toggle, colour picker, calculator; panel closes first |
| [x] | Notification list | grouped, relative timestamps |
| [ ] | Panel profiles | `full`, `essentials`, `minimal` via `theme-set --panel` and `SUPER + CTRL + N` |
| [x] | OSD | volume, mute, mic, brightness keys through `osd.sh`; power events through `power-osd.py` |
| [ ] | Every `notify-send` caller | nightlight, screenrecord, grbfy-toggle, desk-osk, wall-gen, zathura scripts |

swaync is themed by importing waybar's token file, so the waybar generators
retire only after this stage.

## Stage 5: launcher and pickers

Almost every menu goes through three functions in `desk/lib/menu.sh`
(`menu`, `ask`, `getpass`), so a `rofi -dmenu` compatible picker covers them.

| | Piece | Bind | Today |
|---|---|---|---|
| [ ] | App launcher | `SUPER + Space` | `rofi -show drun -show-icons` |
| [ ] | Run prompt | | `rofi -show run` |
| [ ] | Clipboard history | | `clip-picker.sh`: text and image thumbnails, search |
| [ ] | Power menu | `SUPER + ALT + Q`, logo click | `powermenu.sh` |
| [ ] | Desk menu root | `SUPER + ALT + Space` | Style, System, Session |
| [ ] | Wi-Fi (with password prompt) | `SUPER + ALT + N` | `desk-wifi` |
| [ ] | Bluetooth | `SUPER + ALT + B` | `desk-bluetooth` |
| [ ] | Audio devices | `SUPER + ALT + A` | `desk-audio` |
| [ ] | Displays | `SUPER + ALT + D` | `desk-monitor` |
| [ ] | Font | `SUPER + ALT + W` | `desk-font` |
| [ ] | Doctor | | `desk-menu system doctor` |
| [ ] | Keybind hints in menu rows | | derived from the launcher profile width |
| [ ] | Launcher profiles | `SUPER + CTRL + R` | `spotlight`, `squared`, `grid` |
| [ ] | Carousels | `SUPER + W`, `SUPER + SHIFT + W`, `SUPER + CTRL + B/P/N` | `theme-pick`, `wall-pick`, `bar-pick`, `prompt-pick`, `panel-pick` are GTK apps already and can stay as they are |

## Stage 6: remaining bar profiles

`capsules`, `minimal`, `slabs`, `solid`. Extra modules they use beyond
cockpit: `group/distro-group` (app drawer), `custom/power`, `custom/media`,
`group/storage`, `group/system`, native `hyprland/workspaces`.

## Stage 7: extras, after parity

- Calendar popup on the clock (click, not only tooltip)
- Window previews on workspace hover
- Per-app volume in the bar's audio drawer

## Staying as it is

hyprlock, hypridle, the wallpaper toolchain, grim/slurp/wf-recorder, cliphist
storage, `theme-set` as the only writer of theme state.
