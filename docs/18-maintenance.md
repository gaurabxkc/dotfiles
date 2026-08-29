# 18 — Keeping the machine healthy

Arch does not maintain itself, but it does not need much either. This page is the
whole routine: what runs on its own, what you do by hand, and what to check when
something feels off.

If you read nothing else: **`yay -Syu` regularly, and read the output.**

---

## 1. What runs on its own

Three things are automatic. You never invoke them.

| What | When | Why it exists |
|---|---|---|
| `fstrim.timer` | Weekly | Tells the SSD which blocks are free. Without it, an SSD gradually slows down as it runs out of blocks it knows are safe to write. |
| `paccache.timer` | Weekly | Every package you install is cached as a file. The cache never shrinks on its own — this prunes it to the last 2 versions of each package. |
| `95-pacnew-warn.hook` | Every install/upgrade/remove | Prints any `.pacnew` file left behind. See §3. |

Check they are alive:

```sh
systemctl list-timers fstrim.timer paccache.timer
```

**Why keep the last 2 versions rather than 0?** Because a cached package is how
you downgrade when an update breaks something:

```sh
sudo pacman -U /var/cache/pacman/pkg/<package>-<old-version>-x86_64.pkg.tar.zst
```

That escape hatch is worth the disk. (The cache is ~1.9 GB and mostly *current*
versions — it is not junk, and clearing it entirely buys less than you'd think.)

---

## 2. Updating

```sh
yay -Syu
```

That is the whole thing. `yay` updates repo packages *and* AUR packages in one
pass; plain `sudo pacman -Syu` does repo packages only and leaves AUR behind.

**Three rules, in order of how badly breaking them hurts:**

1. **Never `pacman -Sy` without `-u`.** That refreshes the package list without
   upgrading, so the next thing you install is built against versions you do not
   have. This is the classic way to break an Arch system. Always `-Syu`.
2. **Update regularly, not rarely.** Arch is a rolling release. A month of
   deferred updates is a much riskier transaction than four weekly ones.
3. **Read [archlinux.org/news](https://archlinux.org/news/) before a big one.**
   Occasionally a package needs manual intervention, and it is always announced
   there first.

### Upgrading on battery — don't

An interrupted upgrade can leave a broken package database or half-installed
libraries, which is one of the few genuinely hard-to-recover states on this
machine. **Plug in first.** Check before starting:

```sh
upower -i $(upower -e | grep BAT) | grep -E 'state|percentage'
```

### AUR packages need a moment's attention

AUR packages are **build recipes uploaded by other users**, not vetted binaries.
In June 2026 Arch published an advisory about malicious AUR packages, and this
machine has 28 of them. `yay` shows you the `PKGBUILD` diff before building —
that prompt is the security control. Skim it. You are looking for:

- a `source=` URL pointing somewhere unrelated to the project
- `curl ... | bash`, `base64 -d`, `eval $(...)`
- a new `.install` file (those run **as root**)

If a build hangs on a download, the upstream host is probably just down. Skip it
and do the rest:

```sh
yay -Syu --ignore <package>
```

---

## 3. `.pacnew` files — what they are and what to do

When you have edited a config file that a package also ships, pacman will not
overwrite your version. It writes the new one alongside as `file.pacnew` and
moves on. **Nothing warns you by default**, so they silently pile up and `/etc`
drifts further from what the packages expect. Five had accumulated here, the
oldest unnoticed for months.

The hook now prints them after every transaction:

```
( 7/12) Checking for .pacnew and .pacsave files...
  -> /etc/some/config.pacnew
     resolve with: sudo pacdiff
```

To resolve them:

```sh
sudo DIFFPROG=nvim pacdiff
```

`pacdiff` shows each pair side by side and asks what to do. There is no universal
right answer — the decision depends entirely on the file:

| Situation | What to do |
|---|---|
| You never customised it | Take the `.pacnew` |
| You customised it, upstream added new options | Take the `.pacnew`, re-apply your changes |
| You customised it heavily and upstream changed little | Keep yours, delete the `.pacnew` |

A real example from this machine: `/etc/pacman.d/mirrorlist.pacnew` was the stock
Arch template with **every mirror commented out**, against a hand-picked list of
five working ones. Taking it would have left the machine unable to download
anything. This is exactly why the hook warns instead of acting.

---

## 4. Disk

```sh
df -h /                          # root filesystem
du -sh ~/.cache/* | sort -rh | head    # the usual culprit
```

Browser caches are almost always the biggest single item — Brave's was 1.5 GB.
Clearing `~/.cache` is safe; it is a cache, everything in it regenerates.

```sh
pacman -Qqdt                     # orphans: installed as deps, now needed by nothing
sudo pacman -Rns $(pacman -Qtdq) # remove them (safe; check the list first)
```

---

## 5. When something feels wrong

**Start here:**

```sh
desk-doctor              # is the desktop in the state it claims to be in?
desk-doctor --json       # same, for a git hook
desk-doctor --quiet      # exit status only
```

It checks eleven things, all exactly — nothing here infers or guesses, because a
checker with false positives gets ignored and an ignored checker is worse than
none. (That is not a slogan: the first draft of the `lock` section matched the
word `hyprlock` too loosely and flagged seven comments and a variable name
before it was tightened to command position.)

| Section | What it proves |
|---|---|
| generated files | every generated file's `Generated by theme-set (…)` stamp still matches `theme/state`. Catches a clobbered file, a hand-edit, or a generator that silently stopped |
| stow | no package has a real file sitting where its symlink belongs |
| installed names | every palette's ghostty/GTK/Kvantum/btop/bat name, and every font family, exists — **all nine at once**, so a missing name surfaces before you switch to it |
| git | nothing a *tracked config* references is untracked. That is the `scripts/lock.sh` bug, mechanised |
| contrast | WCAG for body text, urgent, borders and dim, across all nine palettes |
| environment | nothing shadowing the generated files — `LS_COLORS`, `EZA_COLORS`, a stray `BAT_THEME` |
| ownership | every unit `install.sh` enables is enabled, every unit it masks is **masked** rather than merely disabled, and `autostart.lua` execs nothing a unit already owns. The lists are read out of `install.sh` rather than repeated — two hand-synced lists is the same bug one level up |
| lock | `hyprlock` is run from exactly one place |
| systemd | no failed units on either manager, `hyprland-session.target` active, and **no mask `install.sh` does not account for** — that last one is the swaync incident, mechanised |
| etc | `system/apply.sh --diff` reports no drift between the repo and `/etc` |
| packages | `packages/*.txt` against `pacman -Qeq` in **both** directions. `install.sh` only ever checked manifest → system, so anything installed by hand and relied on since was missing from a fresh box with no warning |

Known-and-accepted failures go in `theme/doctor-baseline`, one
`section|problem` per line. That file is **tracked on purpose**: a baseline is a
decision, and a decision nobody can review is just a silenced check. Four
entries today: nord's urgent contrast (no brighter red exists in that palette),
the two Quickshell PAM stacks that are recorded but deliberately unapplied while
that locker stays unarmed, and `ttf-iosevka-nerd`, which stays listed even
though this machine feeds itself a hand-built slim subset from
`~/.local/share/fonts/iosevka-slim` — a fresh clone has no such directory and
should get working fonts from the installer.

### You do not have to remember to run it

`desk-doctor.service` runs it once per session and leaves the JSON in
`$XDG_RUNTIME_DIR/desk-doctor.json`; waybar's `custom/doctor` pill reads that
file and shows a count when something is wrong, hiding itself when nothing is —
the same `hide-on-ok` behaviour as the `systemd-failed-units` pill beside it.
Click it for the full report.

Two things about that unit are deliberate. It **sleeps 20s first**, because it
is pulled in by `hyprland-session.target` and would otherwise run while that
target is still activating and report the very things it exists to watch as
broken. And its `ExecStart` is prefixed `-`, because a non-zero exit means the
doctor *found* something — letting that mark the unit failed would be
self-defeating, since the doctor's own `systemd` section reports failed units.

Also reachable by hand from the menu: `SUPER + ALT + Space` → System → Check
desktop.

```sh
systemctl --failed               # any service that failed to start
journalctl -p3 -b                # errors from this boot only
systemd-analyze blame            # what made boot slow
```

**Before you tune anything, measure it — and measure the right thing.** The
cautionary tale for this machine: an investigation once concluded that the
terminal's GPU shaders were burning a third of a CPU core at idle and destroying
battery life. Every measurement had been taken *while an AI agent was actively
running in that terminal*, spinner animating and output streaming. Controlled
tests later showed the shaders cost **0% on a genuinely idle terminal**. The
numbers were real; they just described the agent, not the config.

A useful idle measurement needs the machine **actually idle** — nothing running
in the foreground, and on battery, since the power gauge reads charge rate while
plugged in:

```sh
# unplug first, close everything, wait 30s, then:
for i in 1 2 3; do
  awk '{printf "%.2f W\n", $1/1000000}' /sys/class/power_supply/BAT*/power_now
  sleep 5
done
```

---

## 6. The repo should stay clean

```sh
cd ~/dotfiles && git status
```

**A clean tree is a feature, not a formality.** When `git status` is permanently
noisy, real problems hide in it — that is precisely how `hypr/scripts/lock.sh`
stayed untracked while `hypridle.conf` depended on it, leaving a fresh clone with
a broken screen lock. Files that theme-set regenerates are now gitignored so the
tree stays quiet and genuine drift stands out. See
[06-theme-system.md](06-theme-system.md#generated-and-gitignored--the-four-that-git-never-sees).

Switching themes still dirties ~11 files, and that is fine — it is real
information: *the active theme is not the committed one*. Either commit it or
switch back.

Verify the repo still describes the machine:

```sh
cd ~/dotfiles && ./install.sh --dry-run     # every line should say ok
./system/apply.sh --diff                    # /etc still matches what is recorded
```
