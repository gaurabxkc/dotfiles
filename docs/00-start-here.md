# 00 — Start here

This is the manual for one specific computer: a Lenovo laptop running Arch Linux
with a hand-built desktop. If you have never used a system like this, start here
and read straight down. Nothing below assumes you know what a compositor,
a tiling window manager, or a display manager is.

---

## 1. What this machine is

| | |
|---|---|
| **Laptop** | Lenovo `82R7` — Intel Core i3-1215U (8 threads), Intel UHD graphics, 7.3 GiB RAM |
| **OS** | Arch Linux, kernel 7.1.8-arch1-3 |
| **Desktop** | Hyprland 0.56.2 (a *tiling Wayland compositor*) |
| **Bar** | Waybar |
| **Notifications** | SwayNC |
| **Launcher** | Rofi |
| **Terminal** | Ghostty |
| **Shell** | zsh with a Starship prompt |
| **Editor** | Neovim |
| **Login** | `ly`, set to log in automatically |

There is no GNOME, no KDE, no Windows-style desktop. There is no Start menu and
no taskbar you click to switch apps. Every piece above was chosen and configured
by hand, and each one is a separate program that can be replaced independently.

---

## 2. The five words you need

**Wayland** — the modern way Linux draws things on screen. The older system is
called X11. Some apps still only speak X11; they run through a translation layer
called **XWayland**, which is why you'll occasionally see that word.

**Compositor** — the program that actually draws windows, moves them, and
handles your keyboard and mouse. On Windows or macOS this is baked into the OS.
On Wayland it's a separate program you choose. Here it is **Hyprland**.

**Tiling window manager** — instead of windows floating on top of each other,
they automatically divide up the screen so nothing overlaps. Open a second
window and the first one shrinks to make room. You almost never drag or resize
windows with the mouse; you press keys.

**Workspace** — a virtual screen. This machine has 10 of them, plus three
special hidden ones. Instead of piling 20 windows onto one screen, you put your
browser on workspace 1, your terminal on 2, chat on 3, and jump between them
with `SUPER + 1`, `SUPER + 2`, `SUPER + 3`.

**SUPER** — the Windows key. It's the modifier for essentially every shortcut
here, deliberately, so that shortcuts never collide with what apps use
(`Ctrl`, `Alt`).

---

## 3. The mental model

Read this once and the rest of the docs will make sense.

```
              ly@tty2  (auto-login, no password prompt)
                 │
                 ▼
            Hyprland  ◄── configured in Lua, not a .conf file
                 │           ~/.config/hypr/hyprland.lua
                 │
                 ├── starts, at login ──► waybar    (the bar)
                 │                        swaync    (notifications)
                 │                        hypridle  (idle/sleep timers)
                 │                        hyprlock  (the lock screen)
                 │                        + tray applets, clipboard, wallpaper
                 │
                 └── your windows

     ~/.config/theme/  ◄── one command repaints ALL of the above
```

Two ideas do most of the work in this setup:

**Idea 1 — configs are split into small modules, not one giant file.**
Hyprland's settings are ten Lua files in `hypr/modules/`. Waybar's are fourteen
JSON files in `waybar/modules/`. This means when you want to change your
keybindings you open `binds.lua`, not a 900-line monolith.

**Idea 2 — colours come from one place and are generated into everything else.**
There are ten colour themes. Picking one rewrites the colours in Waybar,
Hyprland, the lock screen, Rofi, btop, Ghostty, GTK apps, Qt apps, the shell
prompt and Neovim — automatically, from a single 14-line palette file.

Idea 2 has a critical consequence: **some config files are machine-written, and
editing them by hand does nothing** — your edit is erased the next time you
switch themes. Which files those are is the single most important thing in these
docs. It's in [06-theme-system.md](06-theme-system.md#what-is-generated), and
every affected file is marked with ⚠ where it's discussed.

---

## 4. Your first ten minutes

Try these in order. `SUPER` is the Windows key.

| Do this | What happens |
|---|---|
| `SUPER + T` | A terminal opens (Ghostty) |
| `SUPER + T` again | A second terminal opens; the first shrinks to share the screen |
| `SUPER + h` / `SUPER + l` | Move focus left / right between them |
| `SUPER + Q` | Close the focused window |
| `SUPER + Space` | App launcher — start typing a name, press Enter |
| `SUPER + 2` | Jump to workspace 2 (empty). `SUPER + 1` goes back |
| `SUPER + B` | Brave browser |
| `SUPER + W` | **Theme picker** — arrow keys to browse, Enter to apply. Watch the whole desktop repaint |
| `SUPER + SHIFT + W` | Wallpaper picker — same idea, but only changes the image |
| `Print` | Screenshot the whole screen to the clipboard |
| `SUPER + Print` | Drag a box to screenshot just that region |
| `SUPER + ALT + L` | Lock the screen (unlock with your password, or the fingerprint reader) |

The complete list is [03-keybindings.md](03-keybindings.md) — that's the page
worth keeping open for the first week.

---

## 5. Two things that will surprise you

**You log in already locked.** Boot goes straight past the login screen (auto-login),
and then Hyprland immediately starts `hyprlock`. So the first thing you see is a
lock screen asking for your password. This is deliberate — it's how you get a
password prompt at all, given that the display manager doesn't ask for one.
See [01-boot-and-session.md](01-boot-and-session.md).

**Windows scroll sideways.** The layout is Hyprland's `scrolling` layout, not the
more common `dwindle`. Open enough windows and the workspace becomes a horizontal
strip that scrolls, rather than slicing the screen into ever-smaller boxes. This
is why guides you find online about "toggling the split direction" don't apply
here. See [02-hyprland.md](02-hyprland.md#layout).

---

## 6. Where everything lives

Configs are managed with **GNU Stow**: the real files live in `~/dotfiles`, and
`~/.config` is full of symlinks pointing at them.

```console
$ ls -l ~/.config/hypr
~/.config/hypr -> ../dotfiles/hypr/.config/hypr
```

Editing either path edits the same file, so you can ignore the indirection most
of the time and just open `~/.config/hypr/…` as these docs describe.

```
~/.config/                  ← mostly symlinks into ~/dotfiles
├── hypr/                   Hyprland: the compositor itself
├── waybar/                 the bar at the top
├── swaync/                 notifications + the control panel
├── hyprlock/               the lock screen
├── rofi/                   the app launcher
├── theme/                  ★ the colour system that drives everything
├── ghostty/  wezterm/      terminals
├── btop/  fastfetch/       terminal apps
├── gtk-3.0/  gtk-4.0/      appearance for normal Linux apps
├── qt5ct/  qt6ct/  Kvantum/  appearance for Qt apps
├── sway/                   an alternate desktop session (a testbed)
└── nvim/                   Neovim — a SEPARATE git repo, tracked on its own

~/.zshrc                    the shell            ← symlink
~/.config/starship.toml     the shell prompt     ← symlink
~/.local/bin/               symlinks into theme/bin/

~/dotfiles/                 ★ the actual git repo — one directory per package
```

Every change is tracked and revertible:

```sh
cd ~/dotfiles && git status && git diff
```

See [12-system-layer.md](12-system-layer.md#the-dotfiles-repo) for how stow works
here and what to do when adding a new config.

---

## 7. How to read the rest of these docs

**If you just want to use the machine:**
[03-keybindings.md](03-keybindings.md) → [04-waybar.md](04-waybar.md) →
[06-theme-system.md](06-theme-system.md)

**If you want to change something:** go straight to
[14-recipes.md](14-recipes.md). It's a cookbook — "how do I change the font",
"how do I add a keybinding", "how do I add an app to the bar" — each with the
exact file and the exact line.

**If something is broken:**
[15-gotchas-and-known-issues.md](15-gotchas-and-known-issues.md) lists the known
rough edges, including several that look like bugs but are deliberate.

**If you want to understand it properly:** read 01 through 13 in order.

**If you are using the touchscreen or tablet mode:**
[20-touch.md](20-touch.md). The Yoga's digitizer, rotation, on-screen keyboard
and fold-back switch. Also explains why `hyprctl keyword` does nothing on this
machine, which will bite you the first time you copy a script off the internet.

**If you are looking at the Quickshell migration:**
[19-quickshell.md](19-quickshell.md). The QML shell that was written to replace
waybar, swaync and rofi. Complete, kept, and dormant — nothing starts it, and
the switch that used to is gone. 04, 05 and 16 describe the live desktop.

---

## 8. The one rule

Before you edit any config file, check whether it's machine-generated.

Generated files say so at the top:

```
# Generated by theme-set (gruvbox-material) -- do not edit manually
```

Some files are only *partly* generated — one line inside an otherwise
hand-written file. `~/.config/ghostty/config` is 156 lines you own and one line
(`theme = …`) that the theme switcher rewrites. Editing the wrong line loses
your work silently, with no error.

The full table is at
[06-theme-system.md § What is generated](06-theme-system.md#what-is-generated).
When in doubt, look there first.
