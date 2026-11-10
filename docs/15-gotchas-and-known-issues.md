# 15 — Gotchas and known issues

Two lists: **things that surprise people but are working as designed**, and
**things that were genuinely broken** — most of which are now fixed.

---

## Behaviour that looks like a bug but isn't

### gnome-keyring never unlocks

**Accepted on 29 Aug 2026, not a bug to fix.**

The keyring daemon's socket starts, but nothing ever hands it a password,
because auto-login means none is typed. `gkr-pam: no password is available for
user` in the journal every boot is this, and it is not going to stop.

**Symptom:** an app keeps asking you to log in again, or reports the Secret
Service is unavailable. Brave already carries the workaround —
`--password-store=basic` in `brave/.config/brave-flags.conf`, because it was
otherwise flip-flopping between v10 and v11 encryption and logging you out.

The three ways out are restoring the login prompt in `/etc/ly/config.ini`,
configuring PAM to unlock the keyring at login, or unlocking by hand per
session. **The decision was made on 29 Aug 2026: keep auto-login, accept the
broken keyring.** Fingerprint auth makes the PAM route awkward anyway — PAM
never sees a password to hand over, so it wants a keyring with an empty one,
which is worse than not having it unlocked.

It is recorded here rather than under "Still open" so it stops reading as
something waiting to be fixed. If an app you care about starts losing
credentials, this is the entry to reread — the answer is a policy change, not a
repair.


### You log in already locked

Boot skips the login prompt entirely (auto-login) and Hyprland then starts
`hyprlock` immediately. The lock screen *is* your password prompt. Working as
designed. → [01](01-boot-and-session.md#why-the-desktop-then-starts-locked)

### There is no `display-manager.service`

Nor a `ly.service`. The unit is the **template instance** `ly@tty2.service`.
Looking for the conventional names finds nothing.
→ [01](01-boot-and-session.md#the-display-manager-ly)

### Windows scroll sideways instead of splitting

The layout is `scrolling`, not `dwindle`. Advice about `togglesplit` and split
directions doesn't apply. → [02](02-hyprland.md#layout)

### Hyprland guides online don't paste in

This config is **Lua**, not `.conf`. There's a translation table at
[02](02-hyprland.md#conf-syntax-vs-lua).

### The keyboard has stopped responding

You're in the presentation submap. Press `Escape`. Only its four bindings work
while it's active. → [03](03-keybindings.md#presentation-submap)

### The magic workspace keys are asymmetric

Toggle is `SUPER + N`, but *move to* is `SUPER + SHIFT + S`. `SUPER + SHIFT + N`
went to night light. Music and scratchpad are consistent.

### Lock is `SUPER + ALT + L`

Not `SUPER + SHIFT + L` — "L" and "l" are the same physical key, and
`SUPER + SHIFT + l` is already move-window-right.

### Qt apps don't match on eight of ten themes

Only catppuccin and gruvbox-material have real Kvantum themes; the rest fall back
to a generic dark one. Nothing can be installed to fix this — no Kvantum theme
exists for them. Closing the gap means hand-authoring Kvantum SVG themes.

### Urgent workspaces on nord are low-contrast

2.46:1, because nord's red (`#bf616a`) is muted by design and the palette has no
brighter alternative.

### monochrome's GTK4 apps fall back to libadwaita

`Adwaita-dark` is the only installed theme that is genuinely neutral grey, and it
ships no `gtk-4.0` directory — so `gen_gtk` warns, removes the GTK4 symlinks, and
GTK4 apps use libadwaita's own dark. That is also neutral grey, so the desktop
still matches; it is a fallback, not a mismatch. Closing it means installing a
grey GTK4 theme (Graphite, Colloid) and recording it in `packages/`. GTK3, GTK2
and XSETTINGS apps are exact.

Its terminals are exact too, for the same reason osaka-jade's are: the collection
ships `ghostty/.config/ghostty/themes/monochrome` itself.

---

## Fixed

Everything below was a real defect. Each entry says what was wrong and what
changed, so the behaviour you remember maps to the behaviour you get.

### The shell switch doubled the state space, permanently

`~/.config/hypr/shell.conf` held one word choosing between the waybar stack and
Quickshell, and **five** files parsed it with their own copy of the same six
lines: `autostart.lua`, `binds.lua`, `waybar-special-fullscreen.lua`,
`Config/Shell.qml`, and an inline copy inside `theme-set`.

It was the right thing while the migration was in flight. Afterwards it meant
every "which shell is live" question had two answers, the branch you were not
running was never exercised, and state applied for one branch leaked into the
other — which is precisely how the masked `swaync.service` below survived five
days past the reason for it.

Retired on 29 Aug 2026. Waybar is the shell; `quickshell/` is dormant code, kept
the way `sway/` and `wezterm/` are kept. `shell.conf` is gone, `pick()` is gone
and its 17 call sites collapsed to the rofi and `desk-menu` commands they
already resolved to on this machine.
→ [19](19-quickshell.md)

### The tree was never clean, so drift had nowhere to stand out

`.gitignore` already ignored three generated files and explained exactly why:
tracking them meant every theme switch dirtied the tree, *"so `git status` was
never clean, and real drift hid in the noise. That is how `scripts/lock.sh`
stayed untracked for days."*

Six more were never added — `waybar/tokens/shape.css` and `fonts.css`,
`btop/themes/`, and the three GTK4 paths that `theme-set` now `ln -sfn`s rather
than writes, so what git stored was a symlink target that changed on every
switch. And `theme-set` was still sedding the wallpaper path straight into the
**tracked** `layout-dashboard.conf`, even though `wall-set` had already been
taught to write the gitignored `layouts/wall.conf` for precisely this reason.
The indirection only half worked: a theme switch rewrote the tracked fallback
while `wall.conf` sat stale beside it.

All six are ignored now, and `theme-set` writes `wall.conf` like `wall-set`
does. **Re-applying the current theme leaves the working tree untouched.** A
switch to a *different* theme still moves twelve tracked files — those are
sed-in-place edits to hand-written files, where ignoring would lose the
hand-written half, so that churn is the accepted price and is documented as
such at the top of `.gitignore`.

### Two owners for one resource, six times over

Nearly every bug fixed on 27 Aug was the same shape, and the shape survived the
fixes. `autostart.lua` started daemons imperatively while systemd and D-Bus
started the same daemons declaratively, so both paths stayed live and raced.

| What | Who else owned it |
|---|---|
| `hypridle` | `autostart.lua`, desk-power's `setsid`, desk-power's `pkill`, **and** an installed `hypridle.service` |
| the two `wl-paste` clipboard watchers | `autostart.lua`, **and** an installed `cliphist.service` |
| `hyprlock` | `lock.sh`'s flock, **and** `desk-power`'s `exec hyprlock`, which walked straight past it |
| `nm-applet` | `autostart.lua`, **and** a waybar left-click that started a second one with different flags |
| `gammastep` | `nightlight.sh`, **and** an installed `gammastep.service` |
| `~/.config/theme/state` | `theme-set` (non-atomically), **and** `wall-set` |

The rule now, written into [01](01-boot-and-session.md): **anything with a
systemd unit or a D-Bus activation file is started by that, never by
`exec_cmd`.** `exec_cmd` is only for programs that have neither.

⚠ And where a unit exists that you do *not* want, **mask it** — do not merely
leave it disabled. `hypridle`, `cliphist`, `waybar` and `gammastep` all ship
units whose vendor preset is `enabled`, so one `systemctl preset-all`, or a
package update reapplying presets, silently starts a second owner with no error
anywhere. `install.sh` records both lists (`USER_ENABLE`, `USER_MASK`) and
`desk-doctor` asserts them.

### desk-power locked the screen the wrong way

`8d2b784` made `lock.sh` the single lock owner, and every trigger was routed
through `loginctl lock-session` to reach it. desk-power's "Lock now" was not: it
ran `exec hyprlock`, holding no flock and invisible to the one `lock.sh` takes,
so a lock from that menu landing near any other trigger was the crash screen
again. It also skipped hypridle's `on_lock_cmd`, so **locking from that menu
left the microphone live**. `powermenu.sh` in the same repo had it right, with a
comment saying why — the two power menus disagreed and the newer one was wrong.

### The bar could not show workspaces past 5, or a stashed scratchpad

Only `ws1`–`ws5` were declared, so opening workspace 8 gave it no pill at all —
no indicator it existed, nothing to click back to. Pills 6–10 are now declared
as overflow: they print empty text, which collapses the widget, unless the
workspace actually exists.

The scratchpad pill asked the compositor which special workspace was *shown*,
which is only true while it is toggled onto the screen. Stashing one therefore
hid the pill even though the windows were still in it — the only indicator that
a scratchpad has anything in it vanished exactly when it became the only way to
know. It now asks whether any `special:*` workspace **has windows** to decide
whether to draw, and uses "is it on screen" only to pick the class.

### playerctld — a fix that a module quietly routed around

`7d02451` removed `-p playerctld` from `waybar-art.sh` and `custom/media`,
because playerctld segfaults on cliamp's MPRIS interface and the 2-second poll
turned one crash into a respawn storm — 5238 in a session.

It is running again, and it is worth knowing why so the fix is not "reapplied"
wrongly. `media.jsonc`'s **built-in `mpris` module** is itself a libplayerctl
client (`ldd /usr/bin/waybar` → `libplayerctl.so.2`), so waybar activates
playerctld over D-Bus at startup regardless of what the scripts pass. **This is
not the storm.** Measured 29 Aug: killing playerctld with waybar running leaves
it gone; only restarting waybar brings it back. One activation per bar start,
not one per poll. The `-p` removal is holding.

So what remains is an idle proxy that will still segfault when cliamp runs,
leaving a coredump and then staying gone. Not worth reverting the `mpris`
module for — it answers two real objections to `custom/media` in config
(`format-stopped` for stale browser players, native `.playing`/`.paused`
classes) that the script needed code for.

**"Staying gone" turned out to be wrong (2026-09-11).** 918 playerctld cores
on 10 Sep and 1921 on 11 Sep, both after a resume. Two corrections:

- **The crash is a playerctld bug, not a cliamp one.** When a player answers a
  forwarded call with a D-Bus error that has *no body*,
  `proxy_method_call_async_callback` (`playerctl-daemon.c:741`) calls
  `g_variant_n_children(NULL)` — the `g_variant_n_children` frame in every
  trace. cliamp sends such errors, and so does a player left stale by a resume.
  Reproduced with a 20-line stub player (`~/.local/src/playerctl-bodyless-error-patch/repro.py`).
  Unfixed on upstream master.
- **playerctld is not optional here.** `mpris.cpp` defaults `player_` to
  `"playerctld"` when the config sets no `"player"`, and media.jsonc sets none —
  so the pill *is* a playerctld client, and D-Bus re-activates it after every
  crash. `"ignored-players": ["playerctld"]` does not change that.

**Do not block playerctld's activation.** Tried twice the same day, and
measured with a fake MPRIS player each time: a user `.service` override routed
through a masked unit, and deleting the system `.service` file with a pacman
hook. Both stopped the crashes, and both left the pill blank, because the
module then has no player at all. Restoring the file brought the title back.

The fix is the patched build in `~/.local/src/playerctl-bodyless-error-patch/`
(`rebuild.sh`, pkgrel `<official>.1`, same scheme as the waybar mpris patch).
Like that one, an official playerctl update silently reverts it.

### A masked swaync.service made a dead notification daemon permanent

Volume and brightness toasts stopped appearing. The keys themselves were fine
-- `binds.lua` calls `scripts/osd.sh`, `osd.sh` runs, `wpctl` and
`brightnessctl` apply the change -- but the toast never drew, because
`osd.sh`'s `notify-send` swallows failure by design (`2>/dev/null || true`, so
a missing daemon never breaks the volume key itself).

The daemon was simply not running. What made that permanent rather than
transient was a leftover from the Quickshell migration:

    ~/.config/systemd/user/swaync.service -> /dev/null

swaync was masked on 2026-08-22 so Quickshell could own
`org.freedesktop.Notifications` instead. `shell.conf` was later switched back to
`waybar`, but the mask stayed. Masking does not stop `autostart.lua` from
running the `swaync` binary -- it kills the **D-Bus activation fallback**, which
is the only thing that recovers a notification daemon that died or never
started:

    dbus-broker-launch: Activation request for 'org.freedesktop.Notifications'
    failed: The systemd unit 'swaync.service' is masked.

So every notification on the machine failed silently, forever, with no way back
short of starting swaync by hand. Unmasked. It is deliberately left **disabled**,
not enabled: `swaync.service` is `WantedBy=graphical-session.target`, and now
that `hyprland-session.target` actually brings that target up, enabling it would
start swaync even under `shell.conf=quickshell` -- where Quickshell owns the
notification name and the two would fight over it. Disabled plus unmasked gives
exactly the wanted behaviour: `autostart.lua` starts it in the waybar branch,
D-Bus activation recovers it if it ever dies, and under Quickshell it never
activates because the name is already owned.

Verified by killing swaync and firing a `notify-send`: it came back on its own,
as a managed unit (`swaync.service: active`) rather than a bare process.

### install.sh's conflict detection had stopped matching

`install.sh --dry-run` greps stow's output for `existing target is neither` to
report a conflict. That was stow's **old** wording; 2.4.1 says `cannot stow X
over existing target Y since neither a link nor a directory`, under a
`WARNING! … would cause conflicts:` banner.

So the grep matched nothing, and `--dry-run` reported every package clean no
matter what was sitting in the way — the one job it exists to do. Both it and
`desk-doctor` (which had inherited the same stale pattern) now key off the
banner line, which stow prints for every conflict kind.

Found by `desk-doctor` on its first real test, which is the entire argument for
having it.

### Waybar's code and office buttons did nothing

`custom/code` ran bare `nvim` — a terminal application with no terminal — and
`custom/office` ran `onlyoffice-desktopeditors`, which isn't installed.

Now `ghostty -e nvim`, and office opens `office.com` in Brave app mode, matching
`mimeapps.list` (which already routed every Office file type to the web apps).
→ `waybar/modules/distro.jsonc`

### SwayNC's record button was a placeholder

`config.json` still contained the literal upstream string
`path/to/your/record.sh`.

Replaced with `hypr/scripts/screenrecord.sh` — a proper start/stop toggle that
writes to `~/Videos`, stops `wf-recorder` with **SIGINT** (SIGTERM leaves an
unplayable file), and, if `wf-recorder` isn't installed, says so in a
notification instead of failing silently.

⚠ **`wf-recorder` is not installed yet.** `sudo pacman -S wf-recorder` to make
the button work.

### Two night lights that disagreed

`hypr/scripts/nightlight.sh` (resident gammastep, `pgrep` state) and
`sway/scripts/nightlight.sh` (pidfile, `gammastep -O`) were both live — the first
on `SUPER + SHIFT + N`, the second on the SwayNC panel toggle. They shared no
state, so the two disagreed about whether night light was on. The Sway one also
recorded the wrong PID (`$!` after `setsid` is setsid's, not gammastep's), so its
"off" branch could fail to kill anything.

The Sway copy is deleted. Everything now calls the Hyprland one, which gained a
`swaync` subcommand emitting the `true`/`false` the panel expects, plus
`notify-send` feedback. `sway/config.d/00-vars.conf` points at it too.

### xsettingsd was written but never reloaded

`gen_xsettingsd` rewrote the config and stopped there. xsettingsd only re-reads
on **SIGHUP**, so X11/XWayland apps kept the old theme until it was restarted by
hand — which is why "GTK3 reloads live" was only ever half true.

`gen_xsettingsd` now sends `killall -HUP xsettingsd` when it's running.

### GTK2 apps never followed the theme

`~/.gtkrc-2.0` is written by nwg-look, and `theme-set` ignored it — so legacy
GTK2 apps stayed on whatever nwg-look last set. `gen_gtk` now patches it too.

### nwg-look silently fought theme-set

Its config had `export-settings-ini`, `export-gtkrc-20`, `export-index-theme`,
`export-xsettingsd` and `export-gtk4-symlinks` all enabled — so running it
rewrote exactly the files and symlinks `theme-set` owns, desyncing the desktop
from `theme/state` with no warning.

All five exports are now `false`. nwg-look still previews themes; `theme-set`
owns the files.

### The cover image was twice as likely to be picked

Each theme folder holds a `theme-<slug>.*` cover for `theme-pick`, which is a
symlink to one of the wallpapers beside it. `theme-set`'s random pick globbed it
in, counting that image twice. `wall-set` already filtered it out, so the two
disagreed.

`theme-set` now uses the same filter: a symlink resolving inside its own folder
is a cover, not a wallpaper.

### bat, fzf and zathura ignored the theme

`BAT_THEME` was pinned to Catppuccin Mocha in `.zshrc`, the `FZF_DEFAULT_OPTS`
colours were a fixed navy palette, and `zathurarc` was hardcoded Catppuccin.

Two new `theme-set` steps:

- **`gen_shell`** writes `theme/generated/shell.sh` with `BAT_THEME` and
  `FZF_DEFAULT_OPTS` derived from the palette. `.zshrc` sources it. Each palette
  gained a `BAT=` field naming the closest available bat theme.
- **`gen_zathura`** patches the colour lines in `zathurarc`. It started at eight
  (document + statusbar); the index and completion panels were still stock grey,
  so `Tab` and `:` stayed un-themed under every palette. Now 27 lines plus
  `set font`.

### zathura's `exec` does not expand `~`

`map <F1> exec "zathura ~/Documents/zathura-keybindings.pdf"` looks right and is
broken. Zathura spawns the command directly — no shell — so the tilde is passed
through as a literal character. The symptom is a blank zathura window that
appeared to open nothing, because it is genuinely trying to load a file named
`~/Documents/zathura-keybindings.pdf`. Nothing is printed anywhere.

Every `exec` in `zathurarc` is therefore wrapped:

```
map <F1> exec "sh -c 'exec zathura \"$HOME/Documents/zathura-keybindings.pdf\"'"
```

The wrapper also fixes the second half of the problem: document paths in
`~/Downloads` are full of spaces, so the file has to reach the script as a
single quoted argument (`"$0"`), not as whatever the spawn splitting produces.

Verified by binding it, pressing the key, and watching the file appear —
`$FILE`/`$PAGE` substitution and the quoting both hold.

### zathura's theme step can fail while reporting success

`gen_zathura` is `sed -i` anchored to `^set <option> `. If a generated line in
`zathurarc` is reformatted — indented, re-quoted, given a trailing comment — the
substitution matches nothing, `sed` still exits 0, and the step prints its green
tick. The only symptom is zathura keeping a previous theme's colour forever.

The generated lines are marked `[gen]` in `zathurarc` and the file opens with a
warning about this. Same class of bug as the stow/`sed` trap in
[12 — System layer](12-system-layer.md): the
config is stowed, so plain `sed -i` would also replace the symlink with a real
file and quietly detach it from the repo.

### fzf-tab got no colours at all

`.zshrc:69` passed `$FZF_DEFAULT_OPTS` to fzf-tab, but the variable wasn't
exported until line 95 — so at that point it was empty.

The theme colours are now sourced in a new section 3.5, **before** the fzf-tab
block.

### compinit ran the slow path on every shell

The daily-cache guard tested `${ZDOTDIR}/.zcompdump`. `ZDOTDIR` is unset, so it
globbed `/.zcompdump`, which never exists — the test never matched and the full
`compinit` ran every time. Now `${ZDOTDIR:-$HOME}`.

### Neovim: two treesitter specs were merged

`lang/treesitter.lua` said `enable = false`, but lazy.nvim's key is **`enabled`**
— so it was never disabled. `lang/treesitter-new.lua` declared the same plugin
against the current API while the old file used the legacy
`nvim-treesitter.config` one. Lazy merged both and one `config` silently won.

Consolidated into a single `lang/treesitter.lua` on the current API, with the
folding and indent setup from `treesitter-autocmd.lua` (which nothing ever
required, so it never ran) folded in as a `FileType` autocmd, plus the
large-file highlight guard preserved. Both extra files deleted.

`<leader>tp` for the node inspector collided with "previous tab" — it's now
`<leader>tI`.

### Neovim: todo-comments was configured twice

`tools/todo-comments.lua` had a bare `setup()` that could clobber the detailed
config in `editor/comments.lua`. Deleted; the elaborate one keeps `]t` / `[t`.

### Neovim: the Python host pointed at Windows

`vim.g.python3_host_prog = "C:/Users/gaura/anaconda3/python.exe"` broke the
Python remote plugin host, and with it molten-nvim. Now `/usr/bin/python3`.

### Neovim: molten couldn't render images

`molten_image_provider = "wezterm"` with WezTerm not installed. Now
`image.nvim`, which drives the Kitty graphics protocol that Ghostty speaks.

### Neovim: every startup printed a spec error

`lang/markdown-render.lua` was commented out in its entirety, so it returned
`nil`. lazy.nvim requires every file under a `plugins/` folder to return a table,
and printed `Invalid spec module: gaurab.plugins.lang.markdown-render` on every
launch. It now returns `{}`, with the commented config preserved beneath it.

### Neovim: snippets referenced missing files

`snippets/package.json` pointed at `./js-ts.json` and `./lua.json`; only
`c.json` exists. The dead entries are removed.

### bash and zsh disagreed

`.bashrc` set `EDITOR=nano` against zsh's `nvim`, prepended an MSYS2 Windows path
to `PATH`, aliased `vimrc` to a Windows directory, and appended `~/.spicetify`
twice. All corrected; `.zshrc` also had `.spicetify` three times, now once.

### The documentation had drifted

- `waybar/README.md` said `tokens/colors.css # ← edit colors here`, contradicting
  its own Colors section. Now points at `theme/palettes/`, and the file tree
  includes `config-sway.jsonc` and `workspace-sway.jsonc`.
- `swaync/README.md` listed grimblast and wl-screenrec; corrected to
  grim/slurp/wl-clipboard and wf-recorder, plus new sections on the token system
  and the shared quick-toggle scripts.
- `swaync/tokens/variables.css` still credited matugen and a wallpaper-derived
  `source_color`. Corrected to `theme-set` and the palette.
- `theme/README.md` gained `wall-set` / `wall-pick` / `wall-audit`, the cover-art
  step in "Adding a theme", the `BAT` token, the xsettingsd correction, and
  `KvDark` instead of `KvArcDark`.

### Everything was uncommitted, and some of it untracked

The repo had ~82 uncommitted changes and no remote, and four files had never been
committed at all — including `hypr/modules/waybar-special-fullscreen.lua`, which
`hyprland.lua` requires, so a fresh clone would have **failed to start
Hyprland**. `docs/` and `README.md` were invisible to git entirely, hidden by the
whitelist `.gitignore`.

All committed, and the repo has since moved to GNU Stow at `~/dotfiles`, which
retires the whitelist: the repo now contains only files worth tracking, so an
ordinary ignore list does the job and a new package needs no `.gitignore` edit.
→ [12](12-system-layer.md#the-dotfiles-repo)

**It came back.** On 29 Aug 2026 the tree held 88 changed paths again, some six
days old, and `binds.lua` was once more calling an untracked script
(`scripts/osd.sh`). The cause was not carelessness: `theme-set` rewrote sixteen
tracked files on every theme switch, so `git status` was *never* clean and real
drift had nowhere to stand out. Committing was not a habit anyone could keep
when the tree was permanently dirty. See "The tree was never clean" below.

### Dead files removed

`hypr/hyprland1.conf` (a stub whose own first line said so), `hypr/install.log`
(a misfiled spicetify log), `hypr/hyprlock.conf.bak`,
`hyprlock/scripts/infonlock.sh` (byte-identical to `battery.sh`),
`playerlayout4.sh`, `listner.sh` (needed dunst),
**`hyprlock_notify_widget.sh`** (rewrote `hyprlock.conf` in place),
`~/.zshrc.pre-oh-my-zsh`, and the empty `kitty/` and `yay/` directories.

`hypr/hyprlock.conf` no longer sources `hyprlock/colors.conf` — verified first
that the live layout references nothing from it. The file stays because the
unused `music.conf` entry point sources it.

### Smaller things

- `input.sensitivity` was `2`, outside the documented `-1.0 … 1.0` range and
  silently clamped. Now `1`.
- `hypr/modules/env.lua` duplicated ~15 variables from
  `environment.d/wayland-toolkit.conf`, so editing one appeared to do nothing.
  It now sets only the session-identity trio and `HYPRCURSOR_SIZE`.
  **Follow-up:** removing the duplicates exposed the fact that `environment.d`
  never applied here at all — `ly` execs Hyprland outside `systemd --user`, so
  the vars had *only* ever worked because `env.lua` set them too. The cursor
  jumped to 24px. `env.lua` now parses `environment.d` itself.
  → [01-boot-and-session](01-boot-and-session.md#why-hyprland-reads-environmentd-itself)
- `udiskie &` in `autostart.lua` — `hl.exec_cmd` is already async. The `&` is gone.
- `docs/` and `README.md` were invisible to git (the whitelist `.gitignore`).
  The whole whitelist is gone now — see the stow migration below.

---

## Still open

### ~~wf-recorder isn't installed~~ — resolved, noticed 29 Aug 2026

It is installed (0.6.0-2) and listed in `packages/pacman.txt`. This entry sat
under "Still open" after the fact, which is the failure this chapter is supposed
to prevent — a gotchas list that lags reality is worse than none.

Worth keeping the warning that came with it: ⚠ don't paste a trailing
`# comment` onto a `pacman -S` line — it reaches pacman as extra package names
and the transaction aborts without installing anything.

### ~~The nvim repo's origin looks wrong~~ — resolved 22 Aug 2026

Neovim was a separate repository whose `origin` pointed at
`github.com/gaurabxkc/.config.git`, the same URL as the parent repo. It is now a
normal stow package inside this repo, imported with `git subtree add`, so there
is only one repository and nothing left to confuse.

Worth recording what that check turned up: **nine of its ten commits had never
been pushed**, and the remote held a single commit. The config existed in one
place and its history in another, with almost nothing in common between them.

### zathura's memory climbs with zoom, and only `a`/`s` gives it back — 1 Sep 2026

Noticed as "zathura is consuming too much RAM", and it is real. Measured on
`11th_ed_Structural_Analysis_by_RC_11th_ed.pdf` (765 pages), this laptop having
7.3 GB total:

| state | RSS |
|---|---|
| just opened | ~170 MB |
| after eight presses of `+` | ~1970 MB |
| after zooming back out with `-` | ~1970 MB (it does **not** come back) |
| after pressing `a` or `s` | ~160 MB |

So the release valve is `a` (fit page) or `s` (fit width). Zooming out does not
free anything — the accumulated renders are only dropped when the adjust mode is
reset. A long session at high zoom is what turns into gigabytes, and on 7.3 GB
that is enough to make the window stop responding to keys, which is how it first
showed up: sideways-scroll keys appearing "not to work" while zathura was busy
thrashing. Hyprland's "Application Not Responding" dialog is the tell.

⚠ `page-cache-size` is **not** the lever, however plausible it looks. `cache=4`
and `cache=25` both ended at 534 MB after an identical zoom-and-scroll sequence,
repeated twice. `zathurarc` used to set it to 25 (with `page-thumbnail-size`
doubled to 8 MB); both lines are gone, replaced by a comment recording the
measurement so they don't get re-added by someone reasoning from first
principles instead of measuring.

This is upstream zathura/mupdf render-cache behaviour, not something the config
causes — no version of this config makes it better or worse.

### Backups exist now, but pushing is still a habit, not a mechanism

The remote is `github.com/gaurabxkc/dotfiles`, and the repo is no longer the
only copy of itself or of nvim's history.

What is *not* solved is the gap between commits and pushes. On 29 Aug 2026 this
repo had **30 unpushed commits on a branch with no upstream, plus 69 modified
files and 19 untracked paths** — seven days of work, including an entire shell
migration and eight bug fixes, living on one SSD. The remote had last heard from
this machine on 22 Aug.

So the failure mode changed shape rather than going away: it used to be "there
is nowhere to push", and it is now "nothing reminds you to". `desk-doctor`
covers drift within the repo but does not check how far ahead of the remote you
are; if that week repeats, this entry is the reason to add it.

⚠ Check what you're publishing before adding any new package. `rclone.conf`
holds an OAuth token, `spotify-player/app.toml` holds a client ID, and
`cliamp`'s `spotify_credentials.json` holds a live OAuth refresh token — none
of the three is tracked, and all three should stay out.

### Inert-but-kept files

Not bugs, and deliberately left in place because they're usable alternatives:

- `hyprlock/layouts/layout1–20.conf` — ~20 alternate lock screen designs. Swap
  one in by editing the `source` line in `hypr/hyprlock.conf`.
- `hyprlock/scripts/` — `playerctlock.sh`, `hlock_mpris.sh`, `location.sh`,
  `weather.sh` are defined as variables but unused by the active layout;
  `cava.sh`, `music-progress.sh`, `stopwatch.sh` and `hyprlock.sh` are
  experiments. All work; none is wired up.
- `wezterm/` — fully configured, WezTerm not installed.
- `sway/` — a deliberate testbed. → [13](13-sway-session.md)
- `quickshell/` — a complete QML shell, dormant since the switch was retired.
  Nothing starts it and reviving it is a manual job with three traps.
  → [19](19-quickshell.md)
- `system/etc/pam.d/quickshell-lock` and `quickshell-fprint` — recorded but
  deliberately **not** applied to `/etc`, because the Quickshell locker is not
  armed. `lock/Auth.qml` names both, so they are kept rather than deleted.
  `desk-doctor` reports them and they are baselined as the decision they are.

---

## If you change any of this

**Commit first, and push.** A commit is your undo; a push is your backup.

**Update this chapter.** A gotchas list that lags reality is worse than none.

---

**Back to:** [00-start-here.md](00-start-here.md) · [14-recipes.md](14-recipes.md)

## `hyprctl keyword` silently does nothing

This config is Lua, and Hyprland answers `hyprctl keyword` with:

```
keyword can't work with non-legacy parsers. Use eval.
```

Exit status is **0**, so a script that does not read stderr sees success and
carries on. Every rotation, gap-tweaking or monitor script written against the
hyprlang config is affected. The replacement is `hyprctl eval '<lua>'`, which
shares the config's Lua state. See [20-touch.md](20-touch.md).

## The on-screen keyboard does not appear when you tap a text field

Deliberate. `wvkbd` is summoned by hand — `SUPER+ALT+K`, the waybar button in
tablet mode, or a four-finger swipe up. Auto-raise needs `squeekboard`, whose
`text-input-v3` focus tracking is unreliable under Hyprland. The reasoning is in
[20-touch.md](20-touch.md).

## Four-finger gestures, not three

`HL.GestureSpec` cannot select an input source, so gestures fire from the
touchpad and touchscreen alike. Three fingers was already taken by workspace
switching, so the keyboard gesture is four.
