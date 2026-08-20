# 13 — The Sway session

An alternate desktop session, kept as a **testbed**. It is deliberately minimal —
four keybindings, no lock screen, no idle management.

You will probably never use it. It's documented because it exists, because it
shares files with the Hyprland setup in ways that can confuse you, and because
it's a useful fallback if Hyprland ever breaks.

---

## What it's for

Its own config header states the intent:

> sway config — the sway counterpart to `~/.config/hypr` (hyprland.lua + modules).
> Split into `config.d/` the same way the hyprland setup is split into modules,
> loaded in numeric order. Shares waybar, rofi, and swaync with the hyprland
> session — those stay in their own top-level dirs untouched.

And the keybindings file is blunter:

> Minimal keybindings — just enough to use sway and get out safely while testing
> the notification center / tray setup. **Not a full binds port.**

Sway is X11-era i3's Wayland successor: same tiling model, mature, very stable.
Having it configured means that if a Hyprland update breaks the desktop, there's
a working graphical session to fall back to.

---

## Booting into it

Change one line in `/etc/ly/config.ini` (needs `sudo`):

```ini
auto_login_session = sway
```

Reboot, or `sudo systemctl restart ly@tty2`.

⚠ **Read the limitations below first.** There is no lock screen and only four
keybindings, so know how to get out (`SUPER + SHIFT + ALT + M`) before you go in.

---

## Structure

```
~/.config/sway/
├── config                    11 lines — just `include config.d/*.conf`
├── config.d/
│   ├── 00-vars.conf            programs and mod keys
│   ├── 40-autostart.conf       what launches at start
│   └── 60-keybindings.conf     four bindings
└── scripts/
    ├── wifi-toggle.sh          ┐ used by SwayNC —
    ├── bluetooth-toggle.sh     │ in BOTH sessions
    └── airplane-toggle.sh      ┘
```

The numbering leaves gaps (`10-`, `20-`, `30-`, `50-`) for input, output,
decoration and window-rule modules that were never written. **There is no
monitor, input, gaps, or window-rule configuration for Sway at all.**

There is no `bar {}` block on purpose — Waybar is the bar here too.

---

## What it shares with Hyprland

| Shared | How |
|---|---|
| **Waybar** | Same directory, different entry file: `config-sway.jsonc` |
| **SwayNC** | Identical — same config, same styles |
| **Rofi** | Identical |
| **Theme** | Waybar and SwayNC follow `theme-set` in both sessions |
| **`launch_brave.sh`** | ⚠ `sway/config.d/00-vars.conf` points at `~/.config/hypr/scripts/launch_brave.sh` |
| **`nightlight.sh`** | ⚠ also under `hypr/scripts/`, since the duplicate here was removed |
| **Environment** | ⚠ `environment.d/wayland-toolkit.conf` reaches Hyprland only — Sway runs without those 13 vars |

⚠ **The Sway session depends on a file under `hypr/`.** If you ever reorganise
`hypr/scripts/`, the Sway config breaks. This is intentional (no point duplicating
the script) but easy to forget.

⚠ **Sway does not get `environment.d`.** `ly` execs the compositor straight from
the tty, so no session is a child of `systemd --user` and nothing applies those
files; Hyprland works around it by parsing them in `env.lua`, and Sway has no
equivalent. Expect wrong Qt theming (`QT_QPA_PLATFORMTHEME`), a 24px cursor
(`XCURSOR_SIZE`) and X11-first toolkit fallbacks here. Starting Sway with
`uwsm start sway` would fix it at the root, for both sessions.
→ [01-boot-and-session](01-boot-and-session.md#why-hyprland-reads-environmentd-itself)

And in the other direction: **the four scripts in `sway/scripts/` are used by
SwayNC in the Hyprland session too.** The directory name is misleading — they
aren't Sway-specific. See
[05-notifications.md](05-notifications.md#quick-toggles-buttons-gridtoggles).

The Waybar variant drops the power button, with a comment explaining why:

```jsonc
// No custom/power here: powermenu.sh calls hyprctl / hyprlock,
// so it belongs to the Hyprland bar only.
```

---

## Keybindings

All four of them:

| Keys | Action |
|---|---|
| `SUPER + t` | Terminal (ghostty) |
| `SUPER + q` | Close window |
| `SUPER + SHIFT + c` | Reload the Sway config |
| `SUPER + SHIFT + ALT + m` | Exit Sway (with a confirmation dialog) |

Everything else falls back to **Sway's built-in defaults**, which are i3's:

| Keys | Action |
|---|---|
| `SUPER + Enter` | Terminal (Sway's default) |
| `SUPER + d` | dmenu launcher |
| `SUPER + 1…9` | Switch workspace |
| `SUPER + SHIFT + 1…9` | Move window to workspace |
| `SUPER + ←↑↓→` | Move focus |
| `SUPER + SHIFT + ←↑↓→` | Move window |
| `SUPER + f` | Fullscreen |
| `SUPER + SHIFT + Space` | Toggle floating |
| `SUPER + h` / `v` | Split horizontal / vertical |

⚠ **Note the collision:** in Hyprland, `SUPER + h/j/k/l` moves focus. In Sway,
`SUPER + h` is *split horizontally* and focus is on the arrow keys. Muscle memory
does not transfer.

`00-vars.conf` defines the same program variables as `binds.lua` — `$term`,
`$browser`, `$youtube`, `$spotify`, the screenshot commands, the cliphist
pipeline — but **almost none of them are bound to anything.** They're groundwork
for a fuller port that was never finished. Wiring them up is a matter of adding
`bindsym` lines to `60-keybindings.conf`.

---

## Autostart

```conf
exec dbus-update-activation-environment --systemd --all \
     WAYLAND_DISPLAY XDG_CURRENT_DESKTOP SWAYSOCK

exec nm-applet
exec blueman-applet
exec udiskie
exec waybar -c ~/.config/waybar/config-sway.jsonc -s ~/.config/waybar/style.css
exec swaync
```

The `dbus-update-activation-environment` line is required — it publishes the
Wayland session variables to the D-Bus activation environment so system tray
icons and portals work. **Hyprland does this itself; Sway doesn't**, so it has to
be explicit here.

Note Waybar is launched with explicit `-c` and `-s` flags, because the default
config file is the Hyprland one.

### What's missing compared to Hyprland

| Not started | Consequence |
|---|---|
| `hypridle` | Nothing dims, locks or sleeps automatically |
| `hyprlock` | **No lock screen at all** |
| `cliphist` watchers | No clipboard history |
| `awww-daemon` | No wallpaper |
| `hyprpolkitagent` | No authentication popups — anything needing admin rights fails |

⚠ **No lock screen is the one that matters.** `swaylock-effects` and `swayidle`
are installed but not configured or started. If you plan to use Sway seriously,
wire them up first.

---

## Full comparison

| | Hyprland | Sway |
|---|---|---|
| Config format | Lua | i3-style text |
| Keybindings | ~60 | 4 + defaults |
| Window rules | 5 | none |
| Special workspaces | 3 | none |
| Gestures | 3-finger swipes | none |
| Per-monitor scaling | eDP-1 at 1.2× | none |
| Lock screen | hyprlock | **none** |
| Idle management | hypridle, 6 stages | **none** |
| Clipboard history | yes | no |
| Wallpaper | awww | no |
| Polkit agent | yes | no |
| Bar | Waybar | Waybar (same, minus the power button) |
| Notifications | SwayNC | SwayNC (identical) |
| Theming | full | Waybar + SwayNC only |

---

## The Sway-only scripts

Three SwayNC quick-toggles. Remember: **these run in both sessions.**

| Script | Does |
|---|---|
| `wifi-toggle.sh` | `nmcli radio wifi on\|off`. `status` prints `true`/`false` |
| `bluetooth-toggle.sh` | `rfkill block\|unblock bluetooth`. Note the polarity flip — blocked reports `false` |
| `airplane-toggle.sh` | `rfkill block\|unblock all`, detected via `rfkill list \| grep -q 'Soft blocked: yes'` |

### There used to be a second night light here

`sway/scripts/nightlight.sh` was a separate implementation (pidfile +
`gammastep -O 4500`) wired to the SwayNC panel toggle, while
`SUPER + SHIFT + N` ran the Hyprland one (resident `gammastep -t 4500:4500 -r`,
`pgrep` state). They shared no state, so the two disagreed about whether night
light was on — and the Sway one recorded the wrong PID (`$!` after `setsid` is
setsid's, not gammastep's), so its "off" branch could fail to kill anything.

It has been deleted. `sway/config.d/00-vars.conf` and the SwayNC button both
point at `hypr/scripts/nightlight.sh` now — which is another place the Sway
session depends on a file under `hypr/`.
→ [15-gotchas](15-gotchas-and-known-issues.md#two-night-lights-that-disagreed)

---

## Removing it

If you're certain you don't want Sway:

```sh
cd ~/.config
git rm -r sway/
sudo pacman -Rns sway swaybg swayidle swaylock-effects
```

⚠ **But first, move `sway/scripts/` somewhere else and update
`swaync/config.json`** — those three toggles are used by the notification panel
in the Hyprland session, and removing them breaks three buttons.

Also remove `!sway/` from `.gitignore`, and drop `waybar/config-sway.jsonc` and
`waybar/modules/workspace-sway.jsonc` if you want the cleanup to be complete.

---

**Next:** [14-recipes.md](14-recipes.md) — how to change things.
