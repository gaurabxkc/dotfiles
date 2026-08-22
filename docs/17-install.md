# 17 — Rebuilding this machine

Until now this repo held the *configuration* for this laptop but not the *path*
to it. The 133 repo packages and 28 AUR packages existed only in one machine's
pacman database; four dependencies were git clones nobody had written down; and
the generated half of the theme system meant a fresh clone produced a desktop
with structure but no colours.

`install.sh` closes that gap. A dead SSD is now an afternoon, not a rebuild
from memory.

---

## Use

```sh
git clone <this repo> ~/dotfiles
cd ~/dotfiles
./install.sh --dry-run     # print every action, change nothing
./install.sh               # do it
```

| Flag | Does |
|---|---|
| `--dry-run` | Reports what each step *would* do. Changes nothing. |
| `--no-packages` | Skips pacman and AUR; just stow, services, theme. |

**It is idempotent.** Every step either checks first or uses a flag that makes a
re-run a no-op — `pacman --needed`, `stow --restow`, `git clone` only when the
directory is absent. Re-running it is the intended workflow, not an edge case.
Run it after any change to confirm the repo still describes the machine.

---

## What it does, in order

| Step | Source of truth |
|---|---|
| 1. Repo packages | `packages/pacman.txt` |
| 2. Bootstrap `yay` if absent | built from the AUR by hand |
| 3. AUR packages | `packages/aur.txt` |
| 4. Unpackaged git clones | `packages/repos.txt` |
| 5. Symlink every stow package | each top-level dir except `.git`, `docs`, `packages` |
| 6. Enable services and timers | the `SYS_ENABLE` list inside the script |
| 7. Seed generated theme files | `theme-set $(current theme)` |

Step 7 matters more than it looks. `theme-set` writes the colour half of about
fifteen configs. Skip it and you get a desktop with every window rule and
keybind in place and no palette anywhere.

---

## Keeping the manifests honest

The package lists are snapshots, and they go stale the moment you install
something. Regenerate before committing:

```sh
pacman -Qqen > packages/pacman.txt   # repo packages
pacman -Qqem > packages/aur.txt      # AUR packages
```

Both files carry their own regeneration command in a header comment, and
`install.sh` strips comments and blank lines before reading them, so the headers
cost nothing.

`packages/repos.txt` is hand-maintained — it is four lines and changes about
once a year.

---

## What it deliberately does not do

- **It does not enable daemons you did not ask for.** The service list is short
  and explicit. An installer that quietly enables things is how a system gets
  slow, which is the entire problem this repo is trying not to have.
- **It does not manage `~/.config/nvim`.** That is its own repository, is
  gitignored here, and is cloned separately. See
  [docs/10-neovim.md](10-neovim.md).
- **It does not touch `/etc`.** Bootloader, mkinitcpio, sysctl and udev live
  outside this repo. See [docs/12-system-layer.md](12-system-layer.md).
- **It does not configure `ly` autologin.** That is a `/etc/ly/config.ini` edit,
  documented in [docs/01-boot-and-session.md](01-boot-and-session.md).

---

## The real test

```sh
./install.sh --dry-run
```

Every line should read `ok`. A `fail` means the repo no longer describes the
machine — a package installed by hand and never recorded, or a stow target with
a real file sitting where a symlink belongs. That is exactly the drift this
script exists to catch, and it is much cheaper to find here than on a fresh
install at 2am.
