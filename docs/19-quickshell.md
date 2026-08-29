# 19 — Quickshell

The QML shell that replaces waybar, swaync and rofi. **Mid-migration**: it is
built and runs, but nothing points at it until you flip one word.

---

## The switch

`~/.config/hypr/shell.conf` holds one word. Gitignored, machine-local.

```
quickshell     -> autostart runs `qs -c shell -d`
anything else  -> autostart runs waybar (swaync follows by D-Bus activation)
```

`modules/autostart.lua` and `modules/binds.lua` both read it, so the keybinds
follow the bar. Under `quickshell` the picker binds become `qs ipc call`;
otherwise they stay the rofi commands they have always been. A missing or
malformed file means waybar, so the failure mode is the stack that works.

This is the rollback. Not a git revert — one word and a relogin.

---

## Layout

```
~/.config/quickshell/
├── shell/                  qs -c shell   the everyday shell
│   ├── Config/             Theme, Fonts, Sizing, Profiles
│   ├── Ipc/                the external control surface
│   ├── Services/           Audio, Brightness, SysStat, Notifs, Launcher, Osd, …
│   ├── Widgets/            Capsule, Drawer, Slider, Icon, Toggle, Picker
│   ├── Bar/                Bar, BarLayout, modules/
│   ├── Panel/              the control centre
│   ├── Notifications/      server-backed toasts
│   ├── Osd/                volume / brightness / mic
│   ├── Launcher/           the picker window
│   └── lib/                ShVars.js, Icons.js, Fuzzy.js, Fmt.js
└── lock/                   qs -c lock    SEPARATE PROCESS, see below
```

`lock/Config`, `lock/lib` and `lock/Widgets` are **symlinks** into `shell/`, so
the palette has one definition. `Ipc.qml` lives outside `Config/` precisely so
those symlinks do not drag the shell's services into the lock process.

---

## The theme, and why five generators retired

`Config/Theme.qml` chains two `FileView`s — `~/.config/theme/state`, then the
palette it names — and derives the same ~50 Material 3 roles `gen_waybar` used
to write into `waybar/tokens/colors.css`. Every role is a binding, so a theme
switch recolours on the next frame.

That is the whole argument for the migration. `gen_waybar`, `gen_fonts`,
`gen_bar`, `gen_panel` and `gen_rofi` existed because waybar and rofi could only
be themed by **writing a file and signalling a reload**. Nothing here needs
generating. They retire when their consumers are uninstalled — **not before**,
because swaync is themed by `@import`ing waybar's token file.

`theme-set` remains the palette authority and the only writer of `state`. The
QML pickers call `theme-set`; they never write `state` themselves, or they would
race its `atomic_write`.

**`reload_all()` calls `qs ipc call theme reload`.** That is not redundant with
`FileView.watchChanges`: `atomic_write` is mktemp + mv, which replaces the
inode, and `QFileSystemWatcher` can silently drop a watch across a
rename-replace. The watch is the fast path; the ipc call is the guarantee.

The bar/launcher/panel **axes survive** — `Profiles.qml` reads them and the
components switch on them. The `.sh` profile files stay so `theme-set` can still
validate the axis and list the choices; they just no longer generate anything.

---

## IPC

```
qs -c shell ipc call theme reload|current
qs -c shell ipc call bar ...
qs -c shell ipc call panel toggle|open|close|dnd
qs -c shell ipc call launcher drun|run|clip|close|count
qs -c shell ipc call menu open <power|theme|bar|launcher|panel|prompt|font|wallpaper|desk>
qs -c shell ipc call osd volume|state
qs -c shell ipc call notifs enable|disable|status
qs -c shell ipc call debug stats|modules|workspaces
qs -c lock   ipc call lock unlock|status
```

`debug` is deliberate, not leftovers. QML's failure mode is a blank rectangle,
not a stack trace, so being able to ask the shell what it currently *believes*
is the difference between "the module works" and "the module drew something".

---

## Adding a bar module

1. Write `Bar/modules/Thing.qml`. Use `StatItem` if it belongs inside a group
   capsule, `Capsule` if it stands alone.
2. Add a `Component` and a `case` in `Bar/BarLayout.qml`.
3. Add the name to the bar profile in `~/.config/theme/bars/*.sh`.

An unmapped name renders a **visible placeholder** with the name in it. waybar
dropped unknown modules silently, which is how a typo in a profile costs an
afternoon.

**Groups are one capsule.** The CSS gave the background, radius and padding to
`#storage` / `#system`, while the modules inside got `padding: 0 8px` and no
background. `StatItem` is not a Capsule for that reason.

---

## The lock screen

**A separate config and a separate process, and that is not stylistic.**

Upstream: if the `WlSessionLock` is destroyed, or quickshell exits, without
setting `locked` back to false, a conformant compositor leaves the screen locked
and painted a solid colour. Quickshell hot-reloads on file save. If the lock
lived in the shell config, **editing any bar module while the screen was locked
would hard-lock the machine**.

### The parachute

```
qs -c lock ipc call lock unlock
```

Verify this from a spare TTY **before** trusting the locker, with
`XDG_RUNTIME_DIR` and `WAYLAND_DISPLAY` exported. `pkill -f 'qs -c lock'` is the
blunt fallback behind it — and note that killing the process *while locked*
leaves the compositor locked, so it is the last resort, not the first.

### Fingerprint does not port for free

hyprlock's fingerprint unlock **never went through PAM**. It has its own fprintd
D-Bus client; `/etc/pam.d/system-auth` contains no `pam_fprintd` at all.
Quickshell has no fprintd binding and no generic D-Bus, so `pam_fprintd` is the
only route — a different code path from the one proven with
`libfprint-goodixtls-55x4`.

Prove it cheaply first, since `/etc/pam.d/sudo` already stacks it:

```
sudo -k && sudo true      # present a finger
```

The two PAM files live in `system/etc/pam.d/`; `sudo ./system/apply.sh` installs
them. They are two files, not one stacked config, because `pam_fprintd` blocks
~30s waiting for a finger and would leave the keyboard dead for that window.

### faillock

`system-auth` runs `pam_faillock`. Repeated wrong passwords lock the **account**
(3 tries / 10 min) and present exactly like a broken lock screen. From a TTY:
`faillock --user gaurab --reset`.

---

## What did NOT move

- **hypridle.** The last three ladder stages need DPMS control and a logind
  sleep-inhibitor FD. Quickshell has no generic D-Bus, and
  `Wayland.IdleInhibitor` is the *Wayland* protocol — it stops the compositor
  idling, not systemd suspending. Different thing.
- **The awww wallpaper toolchain.** `wall-gen`, `walldraw.py`, `mathtype.py`,
  `wall-audit`, `wall-set` are image *generation* with no UI. Only the picker
  moved — the part that existed because rofi cannot show an image.
- **grim / slurp / wf-recorder / cliphist storage.** Solved problems. Only the
  clipboard *picker* moved; the two `wl-paste` watchers still store.
- **`theme-set` itself.** Fifteen of its twenty generators have nothing to do
  with the shell.

---

## Traps, in the order they were hit

**Service singletons are lazy.** They connect on first *binding*, not first
read. An imperative read in a `Timer` returns defaults and never opens the D-Bus
connection — `Networking` reported wifi disabled on a machine that was online,
and `DesktopEntries` returned zero applications. Bind, do not poll.

**`PwObjectTracker` is mandatory.** An untracked `PwNode` never populates its
audio properties and reports a silent zero.

**There is no `font.families` in QML.** Only `family`. The three-tier fallback
chain `fonts.css` declared cannot be expressed; fontconfig does that job, and
icon-only modules name Symbols Nerd Font outright.

**`color` needs `import QtQuick`.** Without it every role property in a
singleton fails to resolve, and it surfaces four levels up the import chain as
"Type Theme unavailable".

**Icon glyphs do not survive being copied.** 22 of the 82 live in the BMP
private use area and arrive as empty strings. `lib/Icons.js` is generated from
the waybar configs **by codepoint** and written as `\u{...}` escapes.

**`hl.layer_rule` takes a spec table**, not a hyprlang string.

**Turning the notification server off does not release the bus name.** It stays
owned by the process until it exits, so swaync cannot restart while the instance
lives. Rolling back means killing quickshell, not calling `disable`.

**`notify-send -A` blocks** until an action is invoked.

**`hyprctl` reports layer geometry in logical pixels, `grim` captures physical.**
On this 1.2-scaled panel they differ by 20%.
