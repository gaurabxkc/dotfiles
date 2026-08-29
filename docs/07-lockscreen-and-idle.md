# 07 — Lock screen and idle behaviour

Two cooperating programs:

- **hypridle** — watches for inactivity and does things in stages: dim, lock,
  screen off, suspend.
- **hyprlock** — the lock screen itself.

Both start at login ([01-boot-and-session.md](01-boot-and-session.md)), and
hyprlock starts *immediately*, so you land on the lock screen every boot.

⚠ **`~/.config/hyprlock/` is the most confusing directory in this repo.** It
contains about twenty layout files, of which exactly one is live, and eleven
scripts, of which four are used. [The map is below](#what-is-actually-live).

---

## The idle escalation

`~/.config/hypr/hypridle.conf`. Six stages, each a `listener` block:

```
   0:00   you stop typing
    │
   4:00   screen dims to 20%  +  "Locking soon" notification
    │
   4:10   keyboard backlight off
    │
   5:00   ★ SCREEN LOCKS
    │
   6:00   display powers off (DPMS)
    │
  10:00   suspend — ONLY if on battery
    │
  30:00   suspend — unconditionally
```

| Timeout | On timeout | On resume |
|---|---|---|
| 240 s | `brightnessctl -s set 20%` + `notify-send "Locking soon"` | `brightnessctl -r` |
| 250 s | `brightnessctl -sd platform::kbd_backlight set 0` | `brightnessctl -rd platform::kbd_backlight` |
| 300 s | `loginctl lock-session` | — |
| 360 s | `hyprctl dispatch 'hl.dsp.dpms({action = "off"})'` | dpms on |
| 600 s | `~/.config/hypr/scripts/battery_suspend.sh` | — |
| 1800 s | `systemctl suspend` | — |

Two details worth noticing:

**`-s` / `-r` are save and restore.** The dim step saves your current brightness
before setting 20%, and resuming restores that exact value rather than jumping to
some fixed default. Same for the keyboard backlight with `-sd` / `-rd`.

**The 10-minute suspend is battery-aware.** `battery_suspend.sh` finds the first
battery via `upower -e | grep -m1 BAT`, exits cleanly if there isn't one (so the
same config works on a desktop), reads its state, and suspends **only if
`discharging`**. Plugged in, the machine sails past 10 minutes and only the
unconditional 30-minute listener eventually fires.

### The `general` block

```ini
lock_cmd         = ~/.config/hypr/scripts/lock.sh
before_sleep_cmd = loginctl lock-session
after_sleep_cmd  = hyprctl dispatch 'hl.dsp.dpms({action = "on"})' ; systemctl restart fprintd
inhibit_sleep    = 1
on_lock_cmd      = playerctl pause 2>/dev/null; wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 1
on_unlock_cmd    = wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 0
```

| Setting | Why |
|---|---|
| `lock_cmd` | `scripts/lock.sh` — locks, and guards against ever starting a second hyprlock; see [The one real lock path](#the-one-real-lock-path) below |
| `before_sleep_cmd` | Locks *before* sleeping, so waking never briefly shows your desktop |
| `after_sleep_cmd` | Wakes the display, then restarts `fprintd`. The fingerprint reader doesn't survive suspend |
| `inhibit_sleep = 1` | Makes systemd wait for the lock to complete before actually sleeping |
| `on_lock_cmd` | Pauses media and **mutes the microphone** on any lock — so nothing keeps broadcasting while you're away |
| `on_unlock_cmd` | Restores the mic. Media stays paused deliberately |

⚠ Note the `;` rather than `&&` in `after_sleep_cmd`. The comment in the file
explains: the `fprintd` restart must still run even if the dpms dispatch hiccups.
`&&` would skip it.

Also note the dispatch strings use **Lua syntax** (`hl.dsp.dpms({action = "on"})`),
matching Hyprland 0.56 — see [02-hyprland.md](02-hyprland.md#conf-syntax-vs-lua).

### Changing the timings

Edit `hypridle.conf`, then:

```sh
killall hypridle && hypridle &
```

To never auto-suspend, delete or comment the 600 s and 1800 s listeners. To lock
sooner, lower the 300 s one — but keep it above the 240 s warning, or you get
locked without notice.

To temporarily prevent all of it (a presentation, a long download):

```sh
systemd-inhibit --what=idle --why="presenting" sleep 3600
killall hypridle          # blunter: no idle handling until you restart it
```

---

## The lock screen

Five different things trigger it:

1. `SUPER + ALT + L`
2. Closing the laptop lid
3. hypridle's 5-minute listener
4. The power menu's "Lock" entry
5. …plus autostart, at every login

### The one real lock path

**Every one of them now goes through `loginctl lock-session`.** That was not
always true, and the reason it matters is worth understanding.

`SUPER + ALT + L` and the power menu used to run `hyprlock` directly. That looks
equivalent — you get a lock screen either way — but it skips hypridle entirely,
and hypridle is what owns `on_lock_cmd`. So locking by keybinding left **the
microphone live and media still playing** behind a locked screen. The two paths
looked the same and behaved differently, which is the worst kind of bug.

Now they all emit the same signal and come back round the same way:

```
SUPER+ALT+L  ─┐
power menu   ─┤
lid close    ─┼─→ loginctl lock-session ─→ logind emits Lock
hypridle 5m  ─┘                                    │
                                                   ▼
                                        hypridle's lock_cmd
                                                   │
                                                   ▼
                                    ~/.config/hypr/scripts/lock.sh
                                                   │
                                     take the flock, confirm no live
                                      hyprlock surface already up
                                                   │
                                                   ▼
                                            exec hyprlock
```

### What `lock.sh` does, and why it exists

It exists for exactly one reason: **never stack two lockers.** Two hyprlocks
fighting over the single `ext_session_lock_v1` end with the loser aborting —
that is the "crash screen". The script does that in three layers:

1. **An flock** on `$XDG_RUNTIME_DIR/hyprlock.lock`, held on fd 9 and
   deliberately *inherited* across the `exec`, so the lock stays held for as
   long as hyprlock itself lives. A second invocation can then tell "a lock is
   already up" atomically instead of guessing.
2. **A layer-surface check**, not a bare `pidof`. hyprlock can survive as a
   process without holding a layer-shell surface (GPU reset on resume, crash,
   orphaned when hypridle exits), which leaves the screen genuinely unlocked
   while `pidof` still thinks it's covered. A loser waits up to 5 s for the
   winner's surface to appear before concluding it's wedged and reclaiming it.
3. **`exec`**, not a plain call, so hyprlock replaces the script rather than
   leaving a shell parked underneath it.

> **Removed:** this script used to run `wall-set --random` before locking, so
> every lock came up on a new wallpaper. That's gone — the lock screen shows
> whatever wallpaper is currently set. Rolling it by hand still works, but
> since hyprlock only reads its config at startup, a roll shows up on the
> *next* lock, not the current one.

**Beginner note:** `loginctl lock-session` does not itself draw anything. It
tells *systemd-logind* "this session is now locked." logind broadcasts that, and
whoever is listening — here, hypridle — decides what to actually do. That
indirection is why every path can behave identically.

### Unlocking

Type your password, **or use the fingerprint reader** — it's enabled:

```ini
auth {
    fingerprint {
        enabled = true
        ready_message   = (Scan finger or type password)
        present_message = Scanning fingerprint...
    }
}
```

This is why hypridle restarts `fprintd` after suspend. Enrol fingers with
`fprintd-enroll`.

---

## What is actually live

`hyprlock.conf` is a thin dispatcher, not the layout. It defines script paths,
sources **one** layout, and configures fingerprint auth.

```ini
$hyprlockDir = $HOME/.config/hyprlock
# colors.conf is deliberately NOT sourced -- see below

$music      = $hyprlockDir/scripts/playerctlock.sh
$album      = $hyprlockDir/scripts/hlock_mpris.sh
$battery    = $hyprlockDir/scripts/battery.sh
$location   = $hyprlockDir/scripts/location.sh
$weather    = $hyprlockDir/scripts/weather.sh
$nowplaying = $hyprlockDir/scripts/music.sh   # works with any MPRIS player

# source = $hyprlockDir/layouts/layout1.conf      ← seven of these,
# source = $hyprlockDir/layouts/layout5.conf         all commented out
…
source = $hyprlockDir/layouts/layout-dashboard.conf   ← ★ THE LIVE ONE
```

### Layouts

| File | Status |
|---|---|
| `layouts/layout-dashboard.conf` | ★ **The only live layout** |
| `layouts/layout1.conf` … `layout20.conf` | ☠ Inert alternates, derived from the HyDE project. Never loaded |
| `layouts/hyprlock.conf`, `layouts/colors.conf` | ☠ Duplicates of the top-level files |
| `colors.conf` | ☠ **Dead code**, and no longer sourced by `hypr/hyprlock.conf`. The active layout defines its palette inline and referenced nothing from it. Kept only because `music.conf` still sources it |
| `music.conf` | ☠ A separate entry point that sources `layout15.conf`. Only used by `scripts/hyprlock.sh`, which nothing calls |

**To try a different layout:** comment out the `layout-dashboard.conf` line and
uncomment one of the others. They're genuinely different designs — big clocks,
avatars, album art. Note most expect `$HOME/.cache/hyde/wall.set` to exist (a
HyDE convention this system doesn't follow), so their wallpaper may be missing.

### Scripts

| Script | Status | What it does |
|---|---|---|
| `battery.sh` | ✅ **used** | Reads `/sys/class/power_supply/BAT0/`, picks an icon from a 10-element array, prints `"NN% <icon>"`. `󰂄` when charging |
| `nowplaying_label.sh` | ✅ **used** | The bottom-left now-playing pill |
| `music.sh` | ✅ **used** (by the above) | Generic MPRIS query CLI: `--title --artist --status --album --length --arturl --source` |
| `playerctlock.sh` | defined, unused | Spotify-only. Downloads album art and blurs it for the background |
| `hlock_mpris.sh` | defined, unused | A cleaner rewrite of the above, with dependency checks and proper cleanup |
| `location.sh` | defined, unused | `ipinfo.io` → "Country, City", cached 24 h |
| `weather.sh` | defined, unused | `wttr.in` icon + condition + temperature, cached 24 h |
| `cava.sh` | ☠ unused | Despite the name, uses no cava — fakes a 48-column equaliser from the system clock |
| `music-progress.sh` | ☠ unused | A progress bar with position smoothing |
| `stopwatch.sh` | ☠ unused | Six-line loop. Assigns to `SECONDS`, which is a bash special variable that already auto-increments |
| `hyprlock.sh` | ☠ **unreachable** | A "music lock" that starts glava. Nothing binds or calls it |

> Four scripts have been deleted: `infonlock.sh` (byte-identical to
> `battery.sh`), `playerlayout4.sh` (near-duplicate of `playerctlock.sh`),
> `listner.sh` (needed dunst, which isn't the notification daemon here), and
> `hyprlock_notify_widget.sh` — which rewrote `hypr/hyprlock.conf` **in place**
> with awk, targeting a block that no longer existed.

---

## The dashboard layout

`layouts/layout-dashboard.conf`, 152 lines.

```
┌────────────────────────────────────────────────┐
│                                    ╭─────────╮ │
│                                    │ 87% 󰂁  │ │  battery pill
│                                    ╰─────────╯ │
│                   09:41                        │  clock, 90pt
│           Saturday, 16 August 2026              │  date, 18pt
│                                                │
│             ┌────────────────┐                 │
│             │ Enter Password │                 │  input field
│             └────────────────┘                 │
│           Welcome back, gaurab                 │
│                                                │
│ ╭──────────────────────────────╮               │
│ │ 󰎆  Song title — Artist       │               │  now playing pill
│ ╰──────────────────────────────╯               │
└────────────────────────────────────────────────┘
     background: your wallpaper, blurred
```

### Widgets

| Widget | Refresh | Detail |
|---|---|---|
| Background | — | `$wall`, blurred 3 passes / size 8, brightness 0.15, contrast 0.89 |
| Clock | 1 s | `date +"%H:%M"`, 90 pt JetBrains Mono NF ExtraBold |
| Date | 12 h | `date +"%A, %d %B %Y"`, 18 pt |
| Greeting | — | `Welcome back, $USER` |
| Input field | — | 300 × 50, `<i>Enter Password</i>`, shows `$FAIL (<b>$ATTEMPTS</b>)` on a wrong password |
| Battery pill | 5 s | `scripts/battery.sh` |
| Now playing | 2 s | `scripts/nowplaying_label.sh` |

`general` options: `grace = 1` (one second after locking during which any keypress
unlocks without a password — stops accidental locks being annoying),
`hide_cursor = true`, `ignore_empty_input = true`, `no_fade_in = true`.

### Two tricks worth knowing

**Rounded backgrounds are faked.** hyprlock labels have no background property, so
each pill is *two* widgets: a `shape` at `zindex 1` and a `label` at `zindex 5`
positioned on top of it. If you move a pill, move both.

**`nowplaying_label.sh` exists because of a parser bug.** From its header:

> Kept out of `hyprlock.conf` because the `${#var}` length syntax it needs
> contains `#`, which hyprlock's config parser treats as a comment and silently
> truncates the line.

A good rule for hyprlock generally: if a command contains `#`, put it in a script.

### ⚠ Generated lines

`theme-set` rewrites the six `$mono_*` colour lines and the `$wall` line by `sed`.
Everything else in the file is yours.

```ini
$wall = /home/gaurab/Pictures/Wallpapers/gruvbox-material/zelda.png
$mono_bright  = rgba(221, 199, 161, 0.95)
$mono_text    = rgba(212, 190, 152, 0.85)
$mono_dim     = rgba(146, 131, 116, 0.70)
$mono_faint   = rgba(124, 111, 100, 0.60)
$mono_surface = rgba(40, 40, 40, 0.55)
$mono_border  = rgba(231, 138, 78, 0.18)
```

The file's header explains the hardcoded path:

> `$wall` is hardcoded because this system's awww wallpaper daemon doesn't
> populate `$HOME/.cache/hyde/wall.set` like the other bundled layouts assume.

`theme-set` and `wall-set` both rewrite that line, so the lock screen always shows
the same wallpaper as the desktop.

---

## Editing the lock screen

hyprlock reads its config **when it locks**, so there's no reload command — just
lock again to see changes.

Test without locking yourself out:

```sh
hyprlock --immediate    # your password still works; Ctrl+C from another TTY if stuck
```

⚠ **Have a way out before you experiment.** If you break the layout badly enough
that the input field doesn't render, you can't type your password. Switch to
another TTY with `Ctrl + Alt + F3`, log in, and `killall hyprlock`.

Common changes:

| Goal | Where |
|---|---|
| Clock size or format | The clock `label` block — `font_size` and the `date` format string |
| Less blurry background | `background { blur_passes / blur_size }`, or `blur_passes = 0` |
| Brighter background | `brightness` (currently `0.15`) |
| Move a widget | Its `position` — and remember to move the paired `shape` too |
| Grace period | `general { grace = N }` seconds |
| Disable fingerprint | `auth { fingerprint { enabled = false } }` in `hyprlock.conf` |

Positions are `x, y` offsets from an anchor, with `halign`/`valign` choosing the
anchor. Negative values move left/down from it.

---

**Next:** [08-shell.md](08-shell.md) — zsh, aliases, and the prompt.
