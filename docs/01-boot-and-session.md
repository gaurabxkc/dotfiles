# 01 — Boot and session startup

What happens between pressing the power button and having a usable desktop.

Worth reading even if you never plan to change it, because two things here
routinely confuse people: **there is no login prompt**, and **the desktop starts
locked**. Both are on purpose, and this chapter explains why.

---

## The chain, end to end

```
  power on
      │
      ▼
  GRUB  ──►  Linux kernel 7.1.8-arch1-3
      │
      ▼
  systemd
      ├── NetworkManager.service      networking
      ├── bluetooth.service           bluetooth
      ├── ufw.service                 firewall
      ├── tailscaled.service          Tailscale VPN
      ├── proton.VPN.service          Proton VPN
      ├── systemd-timesyncd.service   clock sync
      └── ly@tty2.service             ★ the display manager
             │
             │  reads /etc/ly/config.ini → auto_login, no prompt
             ▼
      /usr/share/wayland-sessions/hyprland.desktop
             │
             ▼
      /usr/bin/start-hyprland
             │
             ▼
      Hyprland  ──reads──►  ~/.config/hypr/hyprland.lua
             │
             ├── modules/env.lua        environment variables
             ├── modules/monitors.lua   screen setup
             ├── modules/input.lua      keyboard, touchpad, gestures
             ├── modules/layout.lua     tiling behaviour
             ├── modules/decorations.lua  borders, gaps, blur, animations
             ├── modules/binds.lua      keybindings
             ├── modules/windowrules.lua  per-app rules
             └── modules/autostart.lua  ★ launches everything else
                     │
                     ▼
              waybar, swaync, hypridle, hyprlock, tray applets,
              clipboard watchers, wallpaper daemon, polkit agent
```

Alongside this, and *before* the compositor, `systemd --user` starts your user
services: PipeWire (audio), WirePlumber (audio routing), and ydotool.

---

## The display manager: `ly`

A *display manager* is the program that shows a login screen and starts your
desktop session. This machine uses `ly`, a small text-mode one that runs in the
terminal rather than drawing a graphical login screen.

**It is not set up the way display managers usually are**, and this trips people
up when they go looking for it:

```console
$ systemctl status display-manager.service
Unit display-manager.service could not be found.

$ systemctl status ly.service
Unit ly.service could not be found.
```

Both of those are the normal places to look, and both come up empty. The unit
that is actually running is a **template instance**, bound to a specific TTY:

```console
$ systemctl is-enabled ly@tty2.service
enabled
$ systemctl is-active ly@tty2.service
active
```

The `@tty2` part is the template parameter. The package ships `ly@.service`
(note the bare `@`), and enabling `ly@tty2` creates an instance of it attached to
virtual terminal 2.

### Why there's no password prompt

`/etc/ly/config.ini`, uncommented lines only:

```ini
auto_login_session = Hyprland
auto_login_user    = gaurab
tty                = 2
clock              = %H:%M  %a %b %d
bigclock           = false
numlock            = true
fg     = 7   # text
bg     = 0   # background
border = 5   # accent
label  = 5
error  = 1
```

`auto_login_user` + `auto_login_session` mean ly doesn't ask — it logs straight
in as `gaurab` and starts the Hyprland session.

### Why the desktop then starts locked

Because auto-login skips the password, the password prompt is moved to *after*
the desktop starts. `hypr/modules/autostart.lua:16` launches `hyprlock`
immediately, so the first thing on screen is the lock screen.

Net effect: same security, nicer-looking prompt (and you can use the fingerprint
reader for it). The cost is one real drawback, covered in
[15-gotchas](15-gotchas-and-known-issues.md#gnome-keyring-never-unlocks): the
system keyring is never unlocked, because nothing ever hands it your password.

### Changing it

| Goal | Do this |
|---|---|
| Get a normal login prompt back | Comment out `auto_login_user` and `auto_login_session` in `/etc/ly/config.ini` (needs `sudo`) |
| Move ly to a different TTY | `sudo systemctl disable ly@tty2 && sudo systemctl enable ly@tty1`, and change `tty = 2` in the config to match. **Change both** — they must agree |
| Don't start locked | Remove `hl.exec_cmd("hyprlock")` from `hypr/modules/autostart.lua:16`. Only sensible if you also restore the login prompt |
| Change ly's colours | The `fg`/`bg`/`border`/`label`/`error` numbers are terminal colour indices 0–15, not hex |

---

## Available sessions

```console
$ ls /usr/share/wayland-sessions/
hyprland.desktop  hyprland-uwsm.desktop  sway.desktop
```

| Session | What it is |
|---|---|
| `hyprland.desktop` | **The one in use.** `Exec=/usr/bin/start-hyprland` |
| `hyprland-uwsm.desktop` | Same Hyprland, launched through `uwsm` (a systemd session manager). Unused |
| `sway.desktop` | The alternate Sway session — a testbed. See [13-sway-session.md](13-sway-session.md) |

To boot into Sway instead, change `auto_login_session = Hyprland` to
`auto_login_session = sway` in `/etc/ly/config.ini`. Be aware Sway here is
deliberately minimal — four keybindings, no lock screen — so read chapter 13
first.

---

## Environment variables

Environment variables tell applications they're on Wayland, which theme engine to
use, and how to scale. They're set in **two** places, and understanding the split
matters if you ever edit them.

### 1. `~/.config/environment.d/wayland-toolkit.conf`

The shared half, holding everything that is not session-specific. Nominally
this is a `systemd --user` feature read at login; on this machine `ly` execs the
compositor directly, so the Hyprland session parses the file itself instead —
see [Why Hyprland reads environment.d itself](#why-hyprland-reads-environmentd-itself)
below. Its own header explains the design rule:

> Session-identity vars (`XDG_CURRENT_DESKTOP` etc.) are intentionally NOT here
> — those come from each session's `wayland-sessions/*.desktop` `DesktopNames`
> field instead, since hyprland and sway need different values.

```ini
GDK_BACKEND=wayland,x11,*          # GTK: prefer Wayland, fall back to X11
QT_QPA_PLATFORM=wayland;xcb        # Qt: same idea
SDL_VIDEODRIVER=wayland            # games / SDL apps
CLUTTER_BACKEND=wayland

QT_AUTO_SCREEN_SCALE_FACTOR=1
QT_WAYLAND_DISABLE_WINDOWDECORATION=1
QT_QPA_PLATFORMTHEME=qt5ct         # Qt5 apps read their theme from qt5ct
QT_QPA_PLATFORMTHEME_QT6=qt6ct     # Qt6 apps read theirs from qt6ct
QT_SCALE_FACTOR_ROUNDING_POLICY=PassThrough   # allows fractional scaling

MOZ_ENABLE_WAYLAND=1               # Firefox native Wayland
ELECTRON_OZONE_PLATFORM_HINT=auto  # Electron apps (Discord, VS Code…)

XCURSOR_THEME=Adwaita
XCURSOR_SIZE=16
```

### 2. `~/.config/hypr/modules/env.lua`

Sets **only** what is specific to the Hyprland session, plus the loader that
pulls in the file above:

```lua
-- Reads every ~/.config/environment.d/*.conf and hl.env()s the contents.
local loaded, problems = load_environment_d()

-- Session identity: hyprland and sway need different values,
-- so each session supplies its own.
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-- Hyprland's own cursor implementation, which has no environment.d equivalent.
hl.env("HYPRCURSOR_SIZE", "16")
```

So there's one home for each:

| File | Scope | Applying a change |
|---|---|---|
| `environment.d/wayland-toolkit.conf` | every session | `hyprctl reload`, then restart affected apps |
| `hypr/modules/env.lua` | Hyprland only | `hyprctl reload`, then restart affected apps |

Either way you must restart the apps you care about. A process only ever sees
the environment it was spawned with, so a reload changes nothing that is
already running.

> These two files used to duplicate roughly fifteen variables between them —
> identical values, so nothing misbehaved, but *changing one appeared to do
> nothing* because the other still set it. The overlap has been removed from
> `env.lua`.
> → [15-gotchas](15-gotchas-and-known-issues.md#smaller-things)

### Why Hyprland reads environment.d itself

`environment.d` is a `systemd --user` feature: the user manager parses those
files and hands the result to everything it launches. That only reaches a
compositor started **through** the user manager, i.e. via `uwsm` or a session
`.desktop` wired into systemd.

`ly` does neither. It execs `/usr/bin/start-hyprland` directly from the tty, so
nothing in the session is a child of `user@1000.service`. The user manager still
parses the file perfectly — `systemctl --user show-environment` lists all
thirteen variables — but there is no path from there into Hyprland, and every
client it spawns was missing all of them.

That failure is completely silent, because each variable's absence just means a
toolkit uses its built-in default. It went unnoticed until the mouse cursor
visibly grew: `XCURSOR_SIZE` was unset, so GTK, Qt and XWayland each fell back
to 24 instead of 16.

`load_environment_d()` in `env.lua` closes the gap by parsing the files in
Lua — comments, quotes and `$VAR` expansion included — and calling `hl.env()`
for each entry. `environment.d` remains the single source of truth, and it now
works under a systemd session *and* under `ly`'s bare exec. If the directory
ever goes missing or a line is malformed, the loader raises an `hl.notify()`
rather than failing quietly again.

**The Sway session is still affected.** It has no equivalent loader, so it runs
without those thirteen variables. Booting Sway from `hyprland-uwsm.desktop`'s
equivalent (`uwsm start sway`) would fix it properly, for both sessions, by
making the compositor a real systemd user service.

---

## What starts at login

All of it comes from one function in `hypr/modules/autostart.lua`:

```lua
hl.on("hyprland.start", function()
    hl.exec_cmd("nm-applet")
    hl.exec_cmd("blueman-applet")
    hl.exec_cmd("waybar")

    hl.exec_cmd("systemctl --user start hyprland-session.target")
    hl.exec_cmd("udiskie")
    hl.exec_cmd("awww-daemon")

    -- lock.sh, and the session teardown hook, further down the real file
end)
```

### The one rule about starting things

> **Anything with a systemd unit or a D-Bus activation file is started by that,
> never by `exec_cmd`.** `exec_cmd` is only for programs that have neither.
>
> Where a unit exists that you do *not* want, **mask it** and record why — never
> leave it merely disabled.

This is not style. Every version of "two owners for one resource" this config
has had came from breaking it: swaync started here *and* by D-Bus activation,
hypridle started here *and* by desk-power *and* by a unit, the clipboard
watchers started here *and* shipped as `cliphist.service`.

The second half matters just as much. `hypridle`, `cliphist`, `waybar` and
`gammastep` all ship units whose vendor preset is **`enabled`** — so
`disabled` is not a decision, it is a coin toss waiting for the next
`systemctl preset-all` or preset-reapplying package update. Masked is a
decision. `install.sh` holds both lists as `USER_ENABLE` and `USER_MASK`, and
`desk-doctor`'s `ownership` section reads those lists and asserts them, so the
rule is checked rather than remembered.

What this leaves in `exec_cmd`: `nm-applet`, `blueman-applet`, `waybar`,
`udiskie` and `awww-daemon`, none of which ships a user unit;
`hyprland-session.target`, which is how everything else gets started at all; and
`lock.sh`.

| Program | What it's for | Remove it and… |
|---|---|---|
| `nm-applet` | NetworkManager tray icon | The network icon vanishes from the tray. Waybar's own network module still works |
| `blueman-applet` | Bluetooth tray icon | Same, for Bluetooth |
| `waybar` | The bar | No bar |
| `swaync` | *Not started here.* Its D-Bus activation files point at `swaync.service`, so the first request for `org.freedesktop.Notifications` or `org.erikreider.swaync.cc` starts it — waybar's `swaync-client -swb` does that at login | n/a — there is nothing to remove |
| `hypridle` | *Not started here.* `hypridle.service` is `WantedBy=graphical-session.target`, so the session target starts it and `PartOf=` stops it cleanly. Idle timers: dim, lock, sleep | n/a — disable the unit and the screen never dims, locks or sleeps by itself |
| `hyprlock` | The lock screen | You land straight on the desktop with no password prompt |
| `hyprpolkitagent` | Authentication popups ("enter your password to…") | Anything needing admin rights fails silently |
| `udiskie` | Auto-mounts USB drives | USB sticks don't appear in the file manager |
| `awww-daemon` | Wallpaper daemon | No wallpaper, and the theme switcher's wallpaper step fails |
| `wl-paste … cliphist store` ×2 | *Not started here.* `cliphist-text.service` and `cliphist-image.service` (this repo's `systemd/` package). Two **typed** watchers, because the vendor `cliphist.service` runs one untyped one that takes only the preferred MIME type and so drops images | n/a — disable them and `SUPER + V` shows an empty list |
| `power-osd.py` | *Not started here.* `power-osd.service` (this repo's `systemd/` package). Watches the platform profile with `POLLPRI` and toasts every change, which is the only way `Fn + Q` can have an OSD — the EC handles that key in firmware and emits no keycode to bind. See [03](03-keybindings.md#the-fn-keys-that-are-not-bindable) | n/a — disable it and `Fn + Q` still switches the profile, silently, as it did before |

Notes:

- `hl.exec_cmd` is already asynchronous. This line used to read `udiskie &`; the
  trailing `&` did nothing and has been removed.
- There is **no `~/.config/autostart/` directory**. The XDG autostart mechanism
  you may have read about is not used here at all. This one function is the whole
  story.
- `~/.bash_profile` is stock (`[[ -f ~/.bashrc ]] && . ~/.bashrc`) and plays no
  part in starting the session.

### Adding your own startup program

Add a line inside the function, then reload with `hyprctl reload` (or log out).

```lua
hl.exec_cmd("nextcloud --background")
```

⚠ **Use an absolute path if the program lives in `~/.local/bin`.** Hyprland's
`PATH` does not include it, so `hl.exec_cmd("my-script")` fails **silently — no
error is logged anywhere**. Write `hl.exec_cmd(os.getenv("HOME") ..
"/.local/bin/my-script")` instead. This trap is discussed further in
[02-hyprland.md](02-hyprland.md#the-path-trap).

---

## systemd user services

```console
$ systemctl --user list-unit-files --state=enabled
pipewire.service              audio server
wireplumber.service           audio session/routing manager
pipewire-pulse.socket         PulseAudio compatibility for older apps
xdg-user-dirs.service         creates ~/Documents, ~/Downloads, …
ydotool.service               synthetic keyboard/mouse input
gnome-keyring-daemon.socket   secret storage (see caveat below)
p11-kit-server.socket         crypto token access
```

`~/.config/systemd/user/` contains only symlinks that record which of these are
enabled — there are no custom unit files. You don't normally edit anything there;
use `systemctl --user enable/disable` instead.

`ydotool` is what lets scripts type keystrokes into other windows. It's used
by the presentation submap ([03-keybindings](03-keybindings.md#presentation-submap)).

> ⚠ **gnome-keyring never gets unlocked.** Its socket starts, but nothing hands
> it a password — because auto-login means no password is ever typed at login
> time. Applications that want to store credentials in the system keyring
> silently fall back to a weaker store or forget them on exit. See
> [15-gotchas](15-gotchas-and-known-issues.md#gnome-keyring-never-unlocks).

---

## Diagnosing a session that won't start

If Hyprland fails to come up you land on a text console. From there:

```sh
# The session's own output — the first place to look
cat ~/ly-session.log

# Hyprland's detailed log for the current session
cat /run/user/1000/hypr/*/hyprland.log

# Is the display manager even running?
systemctl status ly@tty2.service

# Check the Lua config parses (syntax errors kill the session)
luac -p ~/.config/hypr/hyprland.lua
```

`~/ly-session.log` is the session's stdout. Early Hyprland startup is recorded
there, and it confirms which config was loaded:

```
DEBUG ]: [cfg] Regular config at /home/gaurab/.config/hypr/hyprland.lua
DEBUG ]: [cfg] Using lua config found at /home/gaurab/.config/hypr/hyprland.lua
```

After startup Hyprland stops writing to stdout and switches to its own log under
`/run/user/1000/hypr/`, so anything that goes wrong *after* login is there, not
in `ly-session.log`.

**To recover from a broken config**, switch to another TTY with
`Ctrl + Alt + F3`, log in, fix the file with `nvim`, and restart with
`sudo systemctl restart ly@tty2`. Since `~/.config` is a git repo, `git diff` and
`git checkout -- hypr/` will show and undo whatever you just broke.

---

**Next:** [02-hyprland.md](02-hyprland.md) — the compositor itself, module by module.
