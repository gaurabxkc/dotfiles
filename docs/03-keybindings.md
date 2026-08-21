# 03 — Keybindings

Every shortcut on this machine. This is the page to keep open for your first week.

**Source:** `~/.config/hypr/modules/binds.lua` (153 lines) plus the presentation
submap in `~/.config/hypr/modules/input.lua`.

Two modifiers are used throughout:

```lua
local mainMod   = "SUPER"           -- the Windows key
local secondMod = "SUPER + SHIFT"
```

Everything is on `SUPER`. That's deliberate — it means no shortcut here can ever
collide with a shortcut inside an application, which all use `Ctrl` or `Alt`.

---

## Cheat sheet

The dozen you'll use constantly:

```
  SUPER + T           terminal              SUPER + Q       close window
  SUPER + Space       app launcher          SUPER + h/j/k/l move focus
  SUPER + B           browser               SUPER + 1…0     switch workspace
  SUPER + F           file manager          SUPER + SHIFT + 1…0  move window there
  SUPER + V           clipboard history     Print           screenshot
  SUPER + W           theme picker          SUPER + ALT + L lock
  SUPER + CTRL + …    element pickers       (B bar, R rofi, P prompt, N panel)
  SUPER + ALT + Space control menu          SUPER + ALT + Q session menu
```

---

## Launching applications

| Keys | Opens | Command |
|---|---|---|
| `SUPER + T` | Terminal | `ghostty` |
| `SUPER + F` | File manager | `nemo` |
| `SUPER + B` | Browser | `~/.config/hypr/scripts/launch_brave.sh` |
| `SUPER + Y` | YouTube | Brave app-mode → `youtube.com` |
| `SUPER + G` | Gemini | Brave app-mode → `gemini.google.com` |
| `SUPER + C` | Canva | Brave app-mode → `canva.com` |
| `SUPER + S` | Spotify | `spotify-launcher` |
| `SUPER + D` | Discord | `vesktop` |
| `SUPER + Space` | **App launcher** | `rofi -show drun -show-icons` |
| `SUPER + SHIFT + Space` | Run a command | `rofi -show run` |
| `SUPER + V` | **Clipboard history** | `cliphist list \| rofi -dmenu -display-columns 2 \| cliphist decode \| wl-copy` |
| `SUPER + SHIFT + N` | Night light toggle | `~/.config/hypr/scripts/nightlight.sh` |

---

## Style pickers

Every one is the same GTK carousel — `←` `→` to browse, click a card to centre
it, `↵` to apply, `Esc` to cancel.

| Keys | Opens | Changes |
|---|---|---|
| `SUPER + W` | **Theme picker** (`theme-pick`) | the palette |
| `SUPER + SHIFT + W` | **Wallpaper picker** (`wall-pick`) | the wallpaper only |
| `SUPER + CTRL + B` | Bar picker (`bar-pick`) | waybar's modules and geometry |
| `SUPER + CTRL + R` | Launcher picker (`launcher-pick`) | rofi's layout |
| `SUPER + CTRL + P` | Prompt picker (`prompt-pick`) | starship's prompt |
| `SUPER + CTRL + N` | Panel picker (`panel-pick`) | swaync's widgets |
| `SUPER + ALT + W` | Font picker (`desk-menu style font`) | the font profile |

The palette and the wallpaper keep `W` because they are the two everything else
hangs off. Each *element* gets `SUPER + CTRL` plus its own initial — the W family
ran out of modifiers at four, and `CTRL` is a modifier nowhere else in
`binds.lua`. Font is the odd one out because it is a rofi list, not a carousel.
All of these are also in the control menu under **Style**.

---

## Control menu

One nested rofi menu over style, system and session — see
[16 — Desk menu](16-desk-menu.md). `desk-menu`'s argv **is** the path into its
tree, so each row below is the same script entered at a different depth; the
menu and these keys cannot drift apart.

| Keys | Opens | Command |
|---|---|---|
| `SUPER + ALT + Space` | **Control menu** (root) | `~/.config/desk/bin/desk-menu` |
| `SUPER + ALT + W` | Font picker | `desk-menu style font` |
| `SUPER + ALT + N` | Wi-Fi | `desk-menu system wifi` |
| `SUPER + ALT + B` | Bluetooth | `desk-menu system bluetooth` |
| `SUPER + ALT + A` | Audio devices | `desk-menu system audio` |
| `SUPER + ALT + D` | Displays | `desk-menu system displays` |
| `SUPER + ALT + Q` | Session / power | `~/.config/hypr/scripts/powermenu.sh` |

> ⚠ `SUPER + ALT` is otherwise taken by `L` (lock), `M` (exit), `F` (maximise)
> and `P` (the presentation submap in `input.lua`). Check those before adding a
> bind on this modifier.

**App mode** (`--app=<url>`) opens a website as its own window with no tabs, no
address bar and no browser chrome — it behaves like a native application and gets
its own entry in the window list.

**`SUPER + Space` vs `SUPER + SHIFT + Space`:** the first (`drun`) searches
installed applications by name and shows icons. The second (`run`) executes a
raw command, like a mini terminal. Use the first almost always.

> ⚠ `SUPER + SHIFT + N` is night light, **not** `SUPER + N` — that's the magic
> workspace. `binds.lua:60` carries a note about exactly this.

---

## Window management

| Keys | Action |
|---|---|
| `SUPER + Q` | Close the focused window |
| `SUPER + h` | Focus left |
| `SUPER + j` | Focus down |
| `SUPER + k` | Focus up |
| `SUPER + l` | Focus right |
| `SUPER + SHIFT + h/j/k/l` | **Move** the window in that direction |
| `SUPER + SHIFT + T` | Toggle floating (window escapes the tiling grid) |
| `SUPER + SHIFT + F` | Toggle fullscreen |
| `SUPER + ALT + F` | Maximize (fills the space *below Waybar*, unlike fullscreen) |
| `SUPER + P` | Toggle pseudo-tiling |
| `SUPER + left-drag` | Move a window with the mouse |
| `SUPER + right-drag` | Resize a window with the mouse |

`h j k l` are vim's direction keys — left, down, up, right. If you don't know
vim: they sit under your right hand on the home row, so you never reach for the
arrow keys.

**Floating vs tiling.** Tiled windows are arranged automatically and can't
overlap. A floating window sits on top and can be dragged and resized freely.
`SUPER + SHIFT + T` switches a window between the two.

**Fullscreen vs maximize.** Fullscreen covers the entire screen including Waybar.
Maximize fills only the area Waybar leaves free. Use maximize when you still want
the clock and tray visible.

**Pseudo-tiling** (`SUPER + P`) lets a window keep its own preferred size while
still occupying a tile slot — useful for dialogs that look wrong stretched.

---

## Workspaces

Workspaces are virtual screens. There are ten numbered ones plus three named,
hidden ones.

| Keys | Action |
|---|---|
| `SUPER + 1` … `SUPER + 9` | Go to workspace 1–9 |
| `SUPER + 0` | Go to workspace 10 |
| `SUPER + SHIFT + 1` … `9` | Move the focused window to workspace 1–9 |
| `SUPER + SHIFT + 0` | Move the focused window to workspace 10 |
| `SUPER + scroll down` | Next workspace |
| `SUPER + scroll up` | Previous workspace |
| 3-finger swipe left/right | Next / previous workspace |

These are generated by a loop, which is why `0` maps to workspace 10:

```lua
for i = 1, 10 do
    local key = i % 10                 -- 10 % 10 == 0
    hl.bind(mainMod .. " + " .. key,           hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key,   hl.dsp.window.move({ workspace = i }))
end
```

### Special (hidden) workspaces

A special workspace overlays the current one rather than replacing it — press the
key and it slides in over whatever you were doing; press again and it's gone.
Think of it as a drawer.

| Keys | Action |
|---|---|
| `SUPER + N` | Toggle the **magic** workspace |
| `SUPER + M` | Toggle the **music** workspace |
| `SUPER + O` | Toggle the **scratchpad** workspace |
| `SUPER + SHIFT + S` | Move the focused window **to** magic |
| `SUPER + SHIFT + M` | Move the focused window **to** music |
| `SUPER + SHIFT + O` | Move the focused window **to** scratchpad |
| 3-finger swipe up *or* down | Toggle the music workspace |

> ⚠ **The magic workspace is asymmetric.** Toggle is `SUPER + N` but *move to* is
> `SUPER + SHIFT + S`, not `SUPER + SHIFT + N` — that combo went to night light.
> Music and scratchpad are consistent (`M`/`SHIFT+M`, `O`/`SHIFT+O`).

Spotify is sent to `music` automatically by a window rule, so `SUPER + M` is
effectively "show/hide Spotify". See
[02-hyprland.md § Window rules](02-hyprland.md#window-rules).

---

## Screenshots

| Keys | Action | Command |
|---|---|---|
| `Print` | Whole screen → clipboard | `grim - \| wl-copy` |
| `SUPER + Print` | Drag a region → clipboard | `grim -g "$(slurp)" - \| wl-copy` |
| `SUPER + SHIFT + P` | Drag a region → **file** | `grim -g "$(slurp)" ~/Pictures/screenshot_$(date +%Y%m%d_%H%M%S).png` |

`grim` captures, `slurp` gives you the crosshair to drag a rectangle. The first
two put the image on the clipboard only — paste it somewhere or it's gone. The
third saves to `~/Pictures/screenshot_20260816_143052.png`.

Region capture also works on windows: `slurp` snaps to window edges as you hover.

---

## Media and hardware keys

All of these carry `{ locked = true }`, meaning **they work while the screen is
locked**. Volume and brightness also have `{ repeating = true }` so holding them
ramps continuously.

| Key | Action | Command |
|---|---|---|
| `XF86AudioRaiseVolume` | Volume up 5% | `wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+` |
| `XF86AudioLowerVolume` | Volume down 5% | `wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-` |
| `XF86AudioMute` | Mute speakers | `wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle` |
| `XF86AudioMicMute` | Mute microphone | `wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle` |
| `XF86MonBrightnessUp` | Brightness up | `brightnessctl -e4 -n2 set 5%+` |
| `XF86MonBrightnessDown` | Brightness down | `brightnessctl -e4 -n2 set 5%-` |
| `XF86AudioNext` | Next track | `playerctl next` |
| `XF86AudioPrev` | Previous track | `playerctl previous` |
| `XF86AudioPlay` / `XF86AudioPause` | Play/pause | `playerctl play-pause` |

The `XF86…` names are what the laptop's function keys actually send — the
speaker, sun and playback icons printed on F1–F12. Depending on your firmware
settings you may need to hold `Fn`.

Two details:

- **`-l 1` on volume up** caps at 100%. Without it, PipeWire happily goes above
  100% and distorts.
- **`-e4 -n2` on brightness** applies an exponential curve with a minimum of 2.
  Perceived brightness isn't linear, so a plain 5% step feels enormous at the
  bottom of the range and invisible at the top. `-n2` stops you from reaching 0
  and blanking the screen with no way to see the keys.

`playerctl` controls whatever MPRIS-capable player is active — Spotify, a browser
tab, mpv, VLC. It follows the most recently active one.

---

## System and session

| Keys | Action |
|---|---|
| `SUPER + ALT + L` | Lock the screen (`hyprlock`) |
| `SUPER + SHIFT + ALT + M` | Log out / exit Hyprland |
| **Close the laptop lid** | Lock immediately |

> ⚠ **Lock is `SUPER + ALT + L`, not `SUPER + SHIFT + L`.** `binds.lua:74`
> explains: "L" and "l" are the same physical key, and `SUPER + SHIFT + l` is
> already move-window-right.

The exit binding tries a helper first and falls back if it isn't installed:

```sh
command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'
```

`hyprshutdown` is not installed, so the fallback is what runs.

The lid switch is bound as a *switch* event rather than a key:

```lua
hl.bind("switch:on:Lid Switch", hl.dsp.exec_cmd("loginctl lock-session"), { locked = true })
```

It calls `loginctl lock-session` rather than `hyprlock` directly, so that systemd
knows the session is locked and hypridle's `lock_cmd` handles the details. That
avoids ever running two lockers at once.

For shutdown and reboot, use the **power button in Waybar** (far right), which
opens a Rofi menu with Lock / Log out / Suspend / Reboot / Shut down.

---

## Presentation submap

For a Bluetooth presentation clicker. `SUPER + ALT + P` toggles it.

| Keys | Action |
|---|---|
| `SUPER + ALT + P` | Enter presentation mode |
| *(inside)* `XF86AudioNext` | Send `Right` arrow — next slide |
| *(inside)* `XF86AudioPrev` | Send `Left` arrow — previous slide |
| *(inside)* `Escape` | Leave |
| *(inside)* `SUPER + ALT + P` | Leave |

Clickers present themselves as media keys, which are already bound to
`playerctl`. Because **Hyprland fires every matching binding**, a global binding
would both skip a track and advance the slide. Isolating them in a submap solves
it.

> ⚠ **Everything else is disabled while this mode is active.** If the keyboard
> appears frozen — no workspace switching, no volume — press `Escape`.

Full rationale in [02-hyprland.md § Presentation submap](02-hyprland.md#presentation-submap).

---

## Adding or changing a binding

Edit `~/.config/hypr/modules/binds.lua`, then `hyprctl reload`.

```lua
-- launch an application
hl.bind("SUPER + E", hl.dsp.exec_cmd("thunar"))

-- a window action
hl.bind("SUPER + X", hl.dsp.window.close())

-- works while the screen is locked, and repeats when held
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("…"), { locked = true, repeating = true })
```

Common dispatchers:

| Dispatcher | Does |
|---|---|
| `hl.dsp.exec_cmd("cmd")` | Run a shell command |
| `hl.dsp.window.close()` | Close the focused window |
| `hl.dsp.window.float({ action = "toggle" })` | Toggle floating |
| `hl.dsp.window.fullscreen({ action = "toggle" })` | Toggle fullscreen |
| `hl.dsp.window.move({ direction = "left" })` | Move the window |
| `hl.dsp.window.move({ workspace = 3 })` | Send the window to workspace 3 |
| `hl.dsp.focus({ direction = "right" })` | Move focus |
| `hl.dsp.focus({ workspace = 3 })` | Go to workspace 3 |
| `hl.dsp.workspace.toggle_special("magic")` | Toggle a special workspace |
| `hl.dsp.submap("name")` | Enter a submap (`"reset"` to leave) |
| `hl.dsp.exit()` | Quit Hyprland |

### Four traps

1. **Absolute paths.** Hyprland's `PATH` has no `~/.local/bin`. A relative
   command fails **silently with no error anywhere**. See
   [02-hyprland.md § The PATH trap](02-hyprland.md#the-path-trap).

2. **Every matching bind fires.** Binding a key that's already bound runs *both*
   actions. Before adding one, check: `grep -n 'YOURKEY' ~/.config/hypr/modules/binds.lua`

3. **Upper and lower case are the same key.** `SUPER + SHIFT + L` and
   `SUPER + SHIFT + l` are identical. This is why locking moved to `ALT + L`.

4. **Reserved combos.** Already taken: all of `SUPER + 0–9`, `SUPER + h/j/k/l`,
   and the letters `T Q F B Y G C S D N M O P V W`, plus their `SHIFT` variants.
   `SUPER + CTRL` is the style-picker family (`B` `R` `P` `N`) and was entirely
   unused before that.
   Free and easy to use: `SUPER + A E I R U X Z` and most `SUPER + ALT + …`.

### Finding a key's name

```sh
wev              # if installed — click and press keys to see their names
hyprctl devices  # lists keyboards, mice, touchpads
```

Modifier names are `SUPER`, `SHIFT`, `ALT`, `CTRL`, joined with `+`.

---

**Next:** [04-waybar.md](04-waybar.md) — the bar across the top.
