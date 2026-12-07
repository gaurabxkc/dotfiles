# 20 — Touchscreen, pen and tablet mode

The Yoga has a Wacom digitizer and folds into a tablet. This is the layer that
makes that usable under Hyprland.

---

## The thing worth understanding first

Touch was never broken at the driver level, and Linux was never the problem.
Before any of this existed, `hyprctl devices` already reported:

```
Tablets:
        wacom-hid-52c6-pen
Touch:
        wacom-hid-52c6-finger
Switches:
        Lenovo Yoga Tablet Mode Control switch
```

All three, detected, with zero configuration. `/sys/bus/iio/devices/` had the
accelerometer too. What "touch doesn't work properly" actually meant was
narrower and more specific: **touch worked only as a mouse that teleports.** Tap
was click, drag was drag, and that was the entire feature set.

Everything a touch device needs *around* the digitizer — an on-screen keyboard,
rotation, a reaction to folding the screen back, hit targets a fingertip can
land on — Hyprland does not ship. It is a keyboard-driven tiling compositor
whose design premise is that your hands are on the home row. GNOME and Plasma on
Wayland do ship that layer, and they are genuinely good at touch. The gap is the
compositor, not the operating system.

---

## What is live

| Piece | Where |
|---|---|
| All touch config, rotation logic, gestures, switch binds | `hypr/modules/touch.lua` |
| Accelerometer → rotation daemon | `desk/bin/desk-rotate` + `systemd/user/desk-rotate.service` |
| On-screen keyboard toggle | `desk/bin/desk-osk` |
| Waybar button (tablet mode only) | `desk/bin/desk-osk-status` + `custom/osk` in `waybar/modules/utils.jsonc` |
| Manual profile switch | `desk/bin/desk-tabletmode` |
| Master switch (rotation + gesture) | `desk/bin/desk-touch` |

| Dock buttons (tablet mode only) | `desk/bin/desk-touch-status` + `waybar/modules/touch.jsonc` |
| Window actions behind those buttons | `desk/bin/desk-touch-window` |
| Browser + Electron touch input | `brave/.config/brave-flags.conf`, `electron/.config/electron-flags.conf` |

Packages: `iio-sensor-proxy` (repo), `wvkbd` (AUR).

`touch.lua` owns everything: rotation, posture, the fold switch, the tablet
profile and all the state. The dock is two waybar buttons and two shell scripts
on top of it, deliberately holding no state of their own.

It does not touch `binds.lua` or `input.lua`. The keyboard config is
untouched by the entire touch layer, which is the constraint it was built
under — the laptop is a laptop first.

Every script here is called by its **repo** path, `~/.config/desk/bin/…`, not by
the `~/.local/bin` symlink. Hyprland's `PATH` has no `~/.local/bin`
([02-hyprland.md](02-hyprland.md)), and a gesture pointing at a name it cannot
resolve does nothing with no error anywhere — which is exactly how a four-finger
swipe goes quietly dead. The symlinks exist too, for typing the commands in a
terminal; nothing in the compositor depends on them.

---

## `hyprctl keyword` does not work on this machine

Worth knowing before you copy any rotation script off the internet, because they
are all written against the hyprlang config and will silently do nothing here:

```
$ hyprctl keyword monitor eDP-1,preferred,auto,1.2
keyword can't work with non-legacy parsers. Use eval.
```

This config is Lua ([02-hyprland.md](02-hyprland.md)), so the runtime entry
point is `hyprctl eval '<lua>'` instead. `hyprctl eval` shares the config's Lua
state — globals defined in `touch.lua` are callable from it — which is why
`desk-rotate` is a twenty-line shell script that calls `DeskTouch.rotate(1)`
rather than a reimplementation of the rotation rules in bash.

### `hyprctl dispatch` is Lua too

The same trap one layer down, and it catches every script that wants to act on a
window rather than on the config:

```
$ hyprctl dispatch togglefloating
error: [string "return hl.dispatch(togglefloating)"]:1: attempt to call a nil
value (global 'togglefloating')
```

`hyprctl` wraps its argument as `return hl.dispatch(<arg>)` and evaluates it, so
a dispatcher *name* arrives as an undefined Lua global. The argument has to be
the dispatcher expression itself:

```
hyprctl dispatch 'hl.dsp.window.float({ action = "toggle" })'
hyprctl dispatch 'hl.dsp.window.close()'
```

These are the same `hl.dsp.*` names `binds.lua` already binds, so a dock button
and its keybind go through one implementation rather than two.

---

## The toggle: `desk-touch`

Touch behaviour is **off in laptop mode**. It wakes up when the screen folds
back and goes away when it unfolds. Nothing to remember.

```
desk-touch            # what is it doing right now
desk-touch off        # force off, even folded back
desk-touch on         # force on, even with the lid open
desk-touch auto       # back to following the fold switch (the default)
desk-touch toggle     # flip between forced-off and auto
```

### What it actually governs

Only two things: **auto-rotation** and the **four-finger keyboard gesture**.

Not the touchscreen itself, and not `hide_on_touch` or the digitizer output
pinning. Those cost nothing with the lid open, and disabling them would only
make touch worse on the occasions you do reach up and tap something. If you ever
want the screen to stop responding to touch entirely while typing, that is
`input:touchdevice:enabled = false` and it is a different change.

### Why it is gated at all

Two things genuinely misbehaved in laptop mode:

- **Auto-rotation.** Tipping the lid past a certain angle is enough for the
  accelerometer to call it portrait. The screen turning sideways while you are
  typing is not a feature.
- **The four-finger swipe.** `HL.GestureSpec` cannot select an input source, so
  it fires from the **touchpad** as readily as from the screen — a four-finger
  swipe while typing would throw an on-screen keyboard over the window with no
  visible cause.

The tablet profile and the keyboard were already posture-bound and needed no
gating.

### Two traps this avoids

**Folding while already tilted.** `monitor-sensor` reports *changes*. Pick the
laptop up in portrait with rotation disabled, then fold it back, and there is no
further change to react to — the orientation it needed already happened and was
dropped. So `desk-rotate` records **every** reading to
`$XDG_RUNTIME_DIR/desk-touch.orientation` whether it is allowed to act or not,
and `DeskTouch.tablet(true)` reads that file on fold and catches up.

**Turning it off while sideways.** `desk-touch off` straightens the screen on
its way out, and unfolding does the same. Otherwise you would be left in
portrait with the thing that rotates it back switched off — and the only way out
would be `hyprctl reload`.

### Where the decision lives

`DeskTouch.enabled()` in `hypr/modules/touch.lua`, next to the state it reads.
`desk-rotate` calls `DeskTouch.auto_rotate()`, which asks permission;
`DeskTouch.rotate()` is the raw apply and always obeys, which is what lets the
fold switch snap to the current orientation and lets `desk-touch off` straighten
up on exit. The shell script re-implements the check only for `status` output.

State is three lines in `$XDG_RUNTIME_DIR/desk-touch.state`: transform,
`laptop|tablet`, `auto|on|off`.

---

## Rotation: the part that is usually broken

The panel and **both** digitizers have to be transformed together:

```lua
hl.monitor({ output = "eDP-1", ..., transform = t })
hl.config({ input = {
    touchdevice = { transform = t, output = "eDP-1" },
    tablet      = { transform = t, output = "eDP-1" },
} })
```

Rotate only the monitor and libinput keeps mapping touch in the panel's native
landscape coordinates. The picture turns, the touch grid does not, and every tap
lands somewhere else — touch the left edge, click the top. It reads as "rotation
broke touch" when it is really two settings that have to move as one. This is
the single most common way a Linux rotation setup is half-done.

Scale is read off the live monitor (`hl.get_monitor("eDP-1").scale`) rather than
hardcoded or re-read out of `monitors.lua` / `monitors.local.lua`; reading the
live value means rotation cannot drift from the 1.2 the panel actually runs at,
whichever layer set it.

### Why rotation survives a theme switch

`theme-set` runs `hyprctl reload` on **every** theme switch, and a reload drops
all runtime state. Orientation is therefore written to
`$XDG_RUNTIME_DIR/desk-touch.state` and re-applied from `config.reloaded`:

```lua
hl.on("config.reloaded", function() DeskTouch.restore() end)
```

Without that, picking a new wallpaper while holding the laptop in portrait would
snap the screen back to landscape for no visible reason. The state file is in
`$XDG_RUNTIME_DIR` deliberately — orientation should not survive a reboot, since
a fresh session starts with the lid open.

---

## Tablet mode

The fold-back switch is bound directly:

```lua
hl.bind("switch:on:Lenovo Yoga Tablet Mode Control switch",
        hl.dsp.exec_cmd("hyprctl eval 'DeskTouch.tablet(true)'"), { locked = true })
```

`locked = true` is hyprlang's `bindl`: without it the bind does not fire while
the session is locked, and folding a locked laptop into tablet mode is a
completely ordinary thing to do.

Tablet mode grows `border_size` 2 → 6 and gaps 4 → 8/10, and gives the cursor a
2-second idle timeout. At scale 1.2 a 2px border is about a third of a
millimetre of glass; a fingertip is ~9mm, and borders are the resize handles.

**Leaving tablet mode restores by running `hyprctl reload`, not by writing saved
values back.** The snapshot-and-restore version does not survive contact:
`general.gaps_out` is a *table* (top/bottom/left/right, see `decorations.lua`),
so it has to be deep-copied and reconstructed, and the snapshot goes stale the
moment `theme-set` reloads with different values. Reload re-reads the committed
config and is correct by construction. There is no reload loop — the reload
re-runs `restore()`, which reads "laptop" from the state file and re-applies
orientation only.

---

## Gestures share a source with the touchpad

`HL.GestureSpec` has no input-source selector — only `fingers`, `direction`,
`action` and friends. A gesture fires from the touchpad **and** the touchscreen,
with no way to say "touchscreen only". That is why the on-screen keyboard is a
**four**-finger swipe up: three fingers is already workspace switching and the
music workspace in `input.lua`, and there is no way to keep them apart by device.

`gestures.workspace_swipe_touch = true` is what enables the touchscreen as a
swipe source at all; the three-finger gestures in `input.lua` were touchpad-only
before it was set.

---

## The touch dock

Three buttons on the right of the bar that exist **only in tablet mode**: float,
close, keyboard.

Each is backed by a script that prints nothing while the lid is open
(`desk-touch-status`, `desk-osk-status`), so they are *absent* rather than dead —
the same trick `custom/doctor` uses. All three share **signal 10**;
`DeskTouch.tablet()` already fires `pkill -RTMIN+10 waybar` on every posture
change, so the dock appears the instant the screen folds and `touch.lua` needed
no change to gain it.

They are listed in all five profiles in `theme/bars/*.sh`, as `custom/osk`
already was. `config.jsonc` is generated — edit the bar profile, not the config.

### Float is the one that earns its place

Hyprland tiles, and a tiled window cannot be dragged or resized by finger: there
is no titlebar to grab and the layout puts it straight back. Floating it makes
it draggable, and tablet mode has already grown `border_size` to 6, so the
resize edges are thick enough to hit.

---

## Do not put rofi behind a touch button

This was tried and removed, and it is worth recording so it is not tried again.

**rofi cannot receive touch at all.** Under Wayland, touch is a separate input
path from the pointer: a client binds `wl_touch` to get it, and Hyprland does
**not** synthesize pointer events for clients that do not — there is no
touch-emulation option in the compositor. rofi binds `wl_seat`, `wl_keyboard`
and `wl_pointer`, and no `wl_touch`:

```
$ strings -a /usr/bin/rofi | grep -oE '^wl_[a-z_]+_interface$' | grep -E 'touch|pointer'
wl_pointer_interface
```

So a tap on a rofi row delivers nothing. Nothing highlights, nothing launches,
and `click-to-exit` never fires — the two things a touch user would try, and the
two ways out, are both dead. It reads exactly like "touch is landing in the
wrong place", because every tap anywhere in the launcher does nothing.

For the record, rofi's layer surface is only the window itself (measured:
x=304 y=160 w=992 h=539 at scale 1.2), **not** a fullscreen grab, so waybar at
y 0..38 stays tappable and the button that opened it still toggles it off. The
escape exists; it is just invisible.

`desk-menu` and every `*-pick` have the same limitation. They are keyboard and
trackpad tools, and that is fine — that is what they have always been.

**If tap-to-launch is ever wanted**, it needs a launcher that binds `wl_touch`.
Any GTK3 one does, via gdk — which is also why the waybar buttons above work.
`wofi`, `fuzzel` and `nwg-drawer` are all in `[extra]`. None is installed, on
purpose: folding the screen back is for reading and browsing, and neither needs
a launcher.

---

## The on-screen keyboard does not auto-raise

**Tapping a text field will not bring the keyboard up.** You summon it, three
ways:

- `SUPER + ALT + K` (not `SUPER+K` — `SUPER+k` is focus-up, and Hyprland does
  not distinguish `K` from `k`)
- the keyboard button in waybar, which appears **only** in tablet mode
- a four-finger swipe up

This is a deliberate trade. `squeekboard` — which is in `[extra]`, so it is the
easier install — does auto-raise by watching `text-input-v3` focus, but that
focus tracking is unreliable enough under Hyprland that the keyboard is
sometimes simply absent when you need it. On a folded-back laptop with no
physical keys, a keyboard you cannot summon is worse than a manual one. `wvkbd`
is a layer-shell surface with a toggle that does the same thing every time.

### The revisit (Hyprland 0.56)

This paragraph said to come back to it if auto-raise ever mattered more than
reliability. Coming back to it: **the original objection no longer holds on its
stated grounds, but it has not been retested.**

Hyprland 0.56.2 advertises every protocol squeekboard needs —
`zwp_input_method_manager_v2`, `zwp_input_method_v2`,
`zwp_text_input_manager_v3`, `zwp_virtual_keyboard_manager_v1`,
`zwlr_layer_shell_v1` — and `squeekboard` 1.43.1 is in `[extra]`, so it is a
one-command install rather than an AUR build.

That is *support*, not *reliability*, and the original complaint was about
reliability: focus tracking that dropped the keyboard when you needed it.
Protocol support does not settle that. What it does settle is that the
experiment is worth running, which it was not before.

To run it — it is deliberately not wired in, and wvkbd stays the default:

```
sudo pacman -S squeekboard
pkill wvkbd-mobintl
squeekboard &
```

Then tap a text field in Brave, in a GTK app and in a terminal. The question is
not whether it *can* raise itself but whether it does so **every** time: on a
folded-back laptop with no physical keys, a keyboard you cannot summon is worse
than a manual one, and that is the trade that put wvkbd here.

Record the answer here either way, so the next person does not re-litigate it
from scratch a third time.

### Height follows orientation

`desk-osk` used to pass a flat `-L 300`, which is ~30% of the 1000px-tall
logical panel and about where a phone keyboard sits — correct, but only in
landscape. Rotated, the panel is 1000x1600 logical and 300px is 19% of it: the
keyboard keeps its landscape height while the screen grows 600px taller, giving
squat wide keys under a wasted band of window.

`osk_height()` now reads the live monitor and gives 30% in landscape (still
exactly 300, so nothing changed there) and 38% in portrait (~608). Geometry
comes off `hyprctl monitors` rather than being hardcoded, for the same reason
`DeskTouch.rotate()` reads `hl.get_monitor().scale` instead of re-reading the
monitor config — the panel runs at scale 1.2 today and this must not silently
drift if that changes. It falls back to 300 if `jq` or `hyprctl` is missing, so
a keyboard still appears on a broken desktop.

---

## Browsers and Electron apps

Without a flag, Chromium treats the digitizer as an emulated mouse: taps are
clicks, drags are text selections, and a page scrolls only by grabbing the
scrollbar. It has real touch handling; it is just off by default on a desktop
Linux build, because most desktop Linux is not a convertible.

`brave-flags.conf`:

```
--touch-events=enabled
--top-chrome-touch-ui=auto
--enable-features=VaapiVideoDecodeLinuxGL,TouchpadOverscrollHistoryNavigation
```

`--top-chrome-touch-ui=auto` gives finger-sized tabs and menus while leaving
Chromium's own detection in charge, so the browser stays compact on the
trackpad.

### The trap: `--enable-features` does not merge

`TouchpadOverscrollHistoryNavigation` shares the existing line rather than
adding a second `--enable-features`. Chromium does **not** merge repeated
occurrences of that flag — the last one wins outright. A second line would have
silently dropped `VaapiVideoDecodeLinuxGL` and taken hardware video decode with
it, with no error anywhere: video would just start eating battery.

Any future feature flag goes on that same line.

### Electron

`electron/.config/electron-flags.conf` carries `--touch-events=enabled`. Arch's
electron wrapper reads it first and then layers the version- and app-specific
files over it, so one line reaches every Electron app launched through the
wrapper.

Not everything Electron-shaped goes through it: `claude-desktop` ships a
compiled ELF launcher rather than the shell script, so it reads no flags file
and there is nothing to give it. `jdownloader2` is Java, not Electron.

**All of these are read at launch.** Folding the screen back does not change a
running browser; the flags apply from the next start. That is why they are set
unconditionally rather than toggled with posture, and none of them make anything
worse with a mouse.

GTK apps already touch-scroll acceptably and need nothing.

---

## What this still does not give you

Setting expectations honestly.

- **No auto-raising keyboard.** You summon it — the dock button, `SUPER+ALT+K`,
  or a four-finger swipe up. See the revisit above.
- **No tap-to-launch.** rofi cannot receive touch; see the section above. Nothing
  is installed to replace it, deliberately.
- **No right-click, no edge swipes.** libinput does not do long-press for
  touchscreens, and `HL.GestureSpec` has neither edge support nor an
  input-source selector.
- **Tiling is still tiling** — but tap float and the window becomes draggable.

This gets to "a tablet you can read and browse on", which is what it is actually
used for. If that ever stops being enough, the honest next step is a GNOME
session for tablet use — GNOME on Wayland has the OSK, gestures, rotation and
tablet mode built in and tested.

---

## Testing it without folding the laptop

```
hyprctl eval 'DeskTouch.tablet(true)'     # dock appears, borders grow, OSK up
desk-touch status                          # posture, rotation, gesture
hyprctl eval 'DeskTouch.tablet(false)'    # dock vanishes, config.reloaded restores
```

If the bar disappears after editing `modules/touch.jsonc`, it is a JSON error:
waybar runs under `waybar.service` with `Restart=on-failure`, so a malformed
module surfaces as a restart loop rather than a visible message. Check
`journalctl --user -u waybar`.

---

## The Quickshell layer (2026-11-18)

With the bar on Quickshell, the shell reads tablet mode itself from
`$XDG_RUNTIME_DIR/desk-touch.state` (`shell/Services/Tablet.qml`). "Active"
means the same as `DeskTouch.enabled()`: folded back, or `desk-touch on`.

While active:

| What | Where |
|---|---|
| Bar, control centre, launcher, toasts draw 1.3x (`Tablet.zoom`) | `Widgets/Zoom.qml` wraps each window's content |
| Tray menu rows 42px | `Widgets/TrayMenu.qml` |
| A tap opens hover drawers (volume, brightness, network, tray); closes 5 s after the finger lifts, or on a second tap | `Widgets/Pill.qml` |
| Bar drops CPU in landscape; also doctor, brightness, now playing in portrait | `Bar/BarLayout.qml` `drops` |
| Swipe down on the bar: control centre | `Bar/Bar.qml` |
| Swipe in from left / right edge: previous / next occupied workspace | `Touch/EdgeSwipes.qml` |
| Swipe up from the bottom edge: launcher, as an icon grid | `Touch/EdgeSwipes.qml`, `Picker/PickerWindow.qml` |
| Keyboard dismiss handle above wvkbd | `Touch/OskHandle.qml` (desk-osk only falls back to the waybar handle when quickshell.service is down) |
| Control centre row: tablet mode auto/off/on, keyboard, rotate 90°, upright | `Panel/Centre.qml`; row shows while folded or the mode is forced |

The edge strips are 8px, on the overlay layer, mapped only while active; the
bottom one steps aside while the keyboard is up.

Testing without folding: `desk-touch on`, then a virtual touchscreen
(`~/.local/share/vtouch/vtouch.c`, `gcc -o vtouch vtouch.c`;
`vtouch tap X Y`, `vtouch swipe X1 Y1 X2 Y2 MS`, coordinates 0..1).
`desk-touch auto` to finish. Forcing "on" also arms auto-rotation, so the
screen may turn if the lid is tilted.

### Round two (2026-11-18)

| What | Where |
|---|---|
| Long-press = right click on bar chips; long-press a tray icon for its menu | `Widgets/Pill.qml`, `Bar/cockpit/TrayChip.qml` |
| Swipe a notification sideways to dismiss (toasts and the panel); short swipes spring back | `Notifications/Card.qml` |
| Rotation lock: 4th line of the state file (`locked`/`free`), `DeskTouch.set_lock()`; panel tile | `touch.lua`, `Services/Tablet.qml`, `Panel/Centre.qml` |
| Overview: workspace strip + live window previews. Tap = go, x or flick up = close, drag onto a workspace = move, Apps button or swipe up on the backdrop = app grid | `Touch/OverviewWindow.qml`, `Services/Overview.qml`; bottom-edge swipe, SUPER+Tab, `qs -c shell ipc call overview toggle` |
| Tablet lock screen: Quickshell lock with its own keyboard + fingerprint | `quickshell/lock/` (`TouchKeyboard.qml`, `pam/password`, `pam/fingerprint`) |

**Lock screen routing.** `lock.sh` runs `qs -c lock` when tablet mode is
active, hyprlock otherwise. If the Quickshell lock exits non-zero (load error,
crash) lock.sh falls back to hyprlock, which can take the lock over because
`misc.allow_session_lock_restore = true` (misc.lua). Tested: kill -9 of the
Quickshell lock while locked hands over to hyprlock. Known wrinkle: after such
a crash hyprlock's fingerprint cannot claim the reader; the password works.

Rescue from a TTY: `qs -c lock ipc call lock unlock` (needs XDG_RUNTIME_DIR and
WAYLAND_DISPLAY), or `pkill -USR1 hyprlock`. Wrong passwords count in
pam_faillock as on hyprlock: `faillock --user $USER --reset` as root.

The PAM files live in the lock config (PamContext.configDirectory), so no
/etc/pam.d changes. `include` does not resolve there, which is why
`pam/password` spells out system-auth's auth lines.

New QML directories (Touch/) are not hot-reloaded: restart quickshell.service
after editing files there.
