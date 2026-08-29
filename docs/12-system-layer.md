# 12 — The system layer

Everything below the desktop: packages, services, audio, portals, networking, and
how the config repo itself is organised.

---

## The machine

| | |
|---|---|
| Model | Lenovo `82R7` |
| CPU | Intel Core i3-1215U — 6 cores / 8 threads, Alder Lake |
| Graphics | Intel UHD (Alder Lake-UP3 GT1) — integrated |
| RAM | 7.3 GiB |
| Display | `eDP-1`, internal, rendered at 1.2× scale |
| External | `HDMI-A-1` |
| OS | Arch Linux, kernel 7.1.8-arch1-3 |

7.3 GiB of RAM and integrated graphics are the two constraints that shaped
several decisions in this config: mpv's cheap scalers, the animation choices, and
why Hyprland's heavy blur is worth reconsidering.

---

## Packages

**149 explicitly installed**, 33 of them from the AUR.

"Explicit" means you asked for it; dependencies pulled in automatically aren't
counted.

```sh
pacman -Qqe          # explicitly installed
pacman -Qqm          # from the AUR (or otherwise not in the repos)
pacman -Qi <pkg>     # details
pactree <pkg>        # dependency tree
```

### The desktop stack

| Category | Packages |
|---|---|
| Compositor | `hyprland` `hypridle` `hyprlock` `hyprpolkitagent` `xdg-desktop-portal-hyprland` |
| Alternate session | `sway` `swaybg` `swayidle` `swaylock-effects` |
| Shell | `waybar` `swaync` `rofi` `ly` |
| Terminal | `ghostty` |
| Audio | `pipewire-audio` `pipewire-pulse` `pipewire-alsa` `pipewire-jack` `wireplumber` |
| Utilities | `grim` `slurp` `cliphist` `wl-clipboard` `brightnessctl` `wtype` `ydotool` `awww` |
| Editor | `neovim` `tree-sitter-cli` |
| Shell tools | `zsh` `zsh-autosuggestions` `zsh-syntax-highlighting` `starship` |

### Modern CLI replacements

This system leans heavily on Rust-based replacements for the classics:

| Instead of | Use |
|---|---|
| `ls` | `eza` |
| `cat` | `bat` |
| `find` | `fd` |
| `grep` | `ripgrep` (`rg`) |
| `du` | `dust` |
| `cd` | `zoxide` (`z`) |
| `top` | `btop` |
| `man` | `tealdeer` (`tldr`) |
| a file manager | `yazi` |

### Themes and fonts

Six GTK theme packages back the theme switcher: `catppuccin-gtk-theme-mocha`,
`dracula-gtk-theme`, `everforest-gtk-theme-git`, `gruvbox-material-gtk-theme-git`,
`kanagawa-gtk-theme-git`, `nordic-theme`, `rose-pine-gtk-theme`,
`tokyonight-gtk-theme-git`. Plus `kvantum-theme-catppuccin-git` and
`kvantum-theme-gruvbox-git` — the only two Kvantum themes, which is why Qt apps
only match on those two themes.

Fonts: `ttf-iosevka-nerd` (terminal), `ttf-jetbrains-mono-nerd` (lock screen),
`ttf-geist` (Waybar), `noto-fonts` + `noto-fonts-cjk` + `noto-fonts-emoji`
(coverage), and several Microsoft-compatible families for documents.

### Hardware-specific

`intel-ucode` (CPU microcode), `intel-media-driver` + `libva-intel-driver`
(video acceleration), `vulkan-intel`, `sof-firmware` (audio),
`libfprint-goodixtls-55x4` (the fingerprint reader — an AUR driver for a Goodix
sensor), `v4l2loopback-dkms` (virtual webcam).

---

## Services

### System

```console
$ systemctl list-unit-files --state=enabled
ly@tty2.service                 display manager (auto-login)
NetworkManager.service          networking
bluetooth.service               bluetooth
ufw.service                     firewall
tailscaled.service              Tailscale VPN
proton.VPN.service              Proton VPN
systemd-timesyncd.service       clock sync
```

### User

```console
$ systemctl --user list-unit-files --state=enabled
pipewire.service                audio server
wireplumber.service             audio routing
pipewire-pulse.socket           PulseAudio compatibility
xdg-user-dirs.service           creates ~/Documents, ~/Downloads, …
ydotool.service                 synthetic input
gnome-keyring-daemon.socket     secret storage
p11-kit-server.socket           crypto tokens
```

```sh
systemctl status <unit>          # is it running?
systemctl --user status <unit>   # for user services
journalctl -u <unit> -b          # its log this boot
journalctl --user -u <unit> -b
```

---

## Audio — PipeWire

PipeWire 1.6.8 with WirePlumber as the session manager. It replaces PulseAudio
and JACK, and provides compatibility layers for both, so applications written for
either still work.

```sh
wpctl status                                        # devices, sinks, clients
wpctl set-volume @DEFAULT_AUDIO_SINK@ 50%
wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
wpctl set-default <id>                              # switch output device
pavucontrol                                         # GUI mixer
```

`wpctl` is what the volume keys call — see
[03-keybindings.md](03-keybindings.md#media-and-hardware-keys).

**If audio breaks:**

```sh
systemctl --user restart pipewire wireplumber
```

**No config files exist for PipeWire here** — it's running entirely on defaults,
which is normal and usually correct.

---

## Portals

XDG desktop portals let sandboxed and Wayland-native applications do things they
can't do directly: open a file picker, take a screenshot, share a screen.

```console
$ cat /usr/share/xdg-desktop-portal/hyprland-portals.conf
[preferred]
default=hyprland;gtk
```

Two backends, in order: `xdg-desktop-portal-hyprland` handles screencast and
screenshot; `xdg-desktop-portal-gtk` handles file dialogs and settings.

**This is what makes screen sharing work** in Discord, browsers and meeting apps.
If screen sharing shows a black screen or no window list, the portal is the thing
to restart:

```sh
systemctl --user restart xdg-desktop-portal xdg-desktop-portal-hyprland
```

`xdg-desktop-portal-wlr` is also installed — a generic wlroots backend, unused
under Hyprland but needed by the Sway session.

---

## Networking

**NetworkManager** manages connections. `nm-applet` provides the tray icon;
Waybar's network module shows status and can toggle Wi-Fi by scrolling.

```sh
nmcli device wifi list           # scan
nmcli device wifi connect <SSID> --ask
nmcli connection show            # saved connections
nmcli radio wifi off             # what Waybar's scroll-down does
nmtui                            # text UI, easiest for a new network
```

**VPNs:** both Tailscale (`tailscaled.service`) and Proton VPN
(`proton.VPN.service`) are enabled.

```sh
tailscale status
tailscale up / down
protonvpn-cli status
```

**Firewall:** `ufw` is enabled.

```sh
sudo ufw status verbose
sudo ufw allow 22/tcp
sudo ufw enable / disable
```

---

## Bluetooth

```sh
bluetoothctl              # interactive: scan on, pair, connect, trust
blueman-manager           # GUI — Waybar's bluetooth icon opens this
rfkill list               # is the radio blocked?
```

`blueman-manager` is floated at 200 × 500 by a window rule.

The four SwayNC quick toggles (Wi-Fi, Bluetooth, airplane, night light) act on
this layer — see [05-notifications.md](05-notifications.md#quick-toggles-buttons-gridtoggles).

---

## The dotfiles repo

`~/dotfiles` is a git repository managed with **GNU Stow**. Your configs live
there as real files; everything under `~/.config` and `~` is a **symlink** into
it.

```console
$ ls -l ~/.config/hypr
~/.config/hypr -> ../dotfiles/hypr/.config/hypr
```

```sh
cd ~/dotfiles
git status
git log --oneline
git diff
git checkout -- <file>     # undo changes to one file
```

Edit either path — `~/.config/hypr/modules/binds.lua` and
`~/dotfiles/hypr/.config/hypr/modules/binds.lua` are the same file.

### How stow works

A **package** is a directory whose inside mirrors your home directory:

```
~/dotfiles/
├── hypr/
│   └── .config/hypr/…        ->  ~/.config/hypr
├── zsh/
│   └── .zshrc                ->  ~/.zshrc
└── gtk/
    ├── .config/gtk-3.0/…     ->  ~/.config/gtk-3.0
    ├── .config/gtk-4.0/…     ->  ~/.config/gtk-4.0
    └── .gtkrc-2.0            ->  ~/.gtkrc-2.0
```

```sh
cd ~/dotfiles
stow -t ~ hypr           # link it into place
stow -D -t ~ hypr        # unlink (files stay in the repo)
stow -R -t ~ hypr        # re-link, after adding or removing files
```

`-t ~` sets the target. Without it stow defaults to the *parent* of the stow
directory, which happens to be `~` here — but pass it anyway so the command
reads unambiguously.

### The packages

| Package | Links |
|---|---|
| `hypr` `hyprlock` `waybar` `swaync` `sway` `rofi` | the desktop |
| `theme` | the colour system |
| `ghostty` `wezterm` | terminals |
| `btop` `fastfetch` `nwg-look` `xsettingsd` | tools |
| `gtk` | `gtk-3.0` + `gtk-4.0` + `~/.gtkrc-2.0` |
| `qt` | `qt5ct` + `qt6ct` + `Kvantum` |
| `xdg` | `mimeapps.list` + `environment.d/` |
| `brave` | `brave-flags.conf` — one file, but the `--load-extension` line in it is what makes the browser follow the theme |
| `yazi` | `theme.toml` only. The flavor beside it is generated and gitignored |
| `git` | `~/.gitconfig`, which `[include]`s the generated colour file |
| `zsh` `bash` `vim` `x11` `starship` | shell and editor dotfiles |

`gtk` and `qt` group several directories because they are one concern, not one
app — you would never want GTK3 themed and GTK4 not.

`README.md` and `docs/` sit at the repo root and are **not** packages. They
document the repo; they don't belong anywhere in `~`.

### Why directory-level links matter

Notice `~/.config/hypr` is a symlink to a **directory**, not a directory full of
per-file symlinks. That is stow's default ("tree folding") and it is
load-bearing here.

`theme-set` rewrites generated files with `sed -i` and `mktemp` + `mv`. Both
*replace* a file rather than writing through it — which would turn a per-file
symlink into a regular file and silently detach it from stow. With a folded
directory the write lands on a real file inside the repo, so nothing breaks.

Two files can't be folded, because they sit directly in a directory stow doesn't
own: `~/.gtkrc-2.0` and `~/.config/starship.toml`. Both are written by
`theme-set`, so its writes are symlink-aware — every `sed -i` passes
`--follow-symlinks`, and the `mv`-based writes resolve the target with
`readlink -f` first.

⚠ **Don't stow with `--no-folding`.** It forces per-file symlinks and reintroduces
exactly this problem.

### Adding a new config

```sh
mkdir -p ~/dotfiles/foo/.config
mv ~/.config/foo ~/dotfiles/foo/.config/foo    # move, don't copy —
cd ~/dotfiles && stow -t ~ foo                 # stow won't fold onto an
                                               # existing directory
```

Moving rather than copying matters: if `~/.config/foo` still exists, stow links
each file individually instead of folding the directory.

No `.gitignore` edit needed — that was a quirk of the old layout, where the repo
*was* `~/.config` and had to ignore 4.6 GB of browser cache by ignoring
everything and re-allowing each directory by name.

### Not in this repo

| Path | Why |
|---|---|
| `~/.config/nvim` | Its own git repo. Left in place, unstowed, versioned independently |
| `ghostty/.config/ghostty/shaders/` | Also its own repo. It lives inside the ghostty package because `ghostty/config` references that path and it must travel with the folded directory — but it is gitignored |
| `theme/…/state`, `theme/…/generated/` | Runtime, rewritten on every theme switch |

### Backups

**The remote is `github.com/gaurabxkc/dotfiles`.** A commit is no longer your
only undo — but an *unpushed* commit still is, and this repo has gone a week at
a time without a push. See
[15](15-gotchas-and-known-issues.md#backups-exist-now-but-pushing-is-still-a-habit-not-a-mechanism).

```sh
cd ~/dotfiles
git remote add origin git@github.com:you/dotfiles.git
git push -u origin main
```

⚠ **Before pushing anywhere public**, check what's included. `rclone.conf` holds
an OAuth token and `spotify-player/app.toml` holds a client ID — neither is in
this repo, and both should stay out.

### Setting up a new machine

**There is now one command.** It installs the packages, clones the unpackaged
repos, stows everything, enables the services, and seeds the generated theme
files — in that order, because the order matters:

```sh
git clone git@github.com:you/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh --dry-run     # print every action, change nothing
./install.sh               # do it
```

Full detail in **[17-install.md](17-install.md)**. The short version of why it
exists: before it, the 133 repo packages, 28 AUR packages and four git clones
this desktop needs existed **only in one laptop's pacman database**. The repo had
the configuration but no path to it, so a dead SSD meant rebuilding from memory.

Stow still refuses rather than overwrites if a real file is in the way, so a
half-configured machine fails loudly instead of losing your data.

`--dry-run` is also a **drift detector**. Every line should read `ok`; a `fail`
means the repo has stopped describing the machine — usually a package installed
by hand and never recorded. Run it occasionally, not just on a new box.

One thing still lives outside `install.sh` on purpose:

- **Everything in `/etc`** — see `system/` below.

(`~/.config/nvim` used to be the other. It is a normal stow package as of
22 Aug 2026 — see [10-neovim.md](10-neovim.md).)

### `system/` — the `/etc` layer

Everything else in this repo is stowed into `$HOME`. `system/` is not: those
files live in `/etc`, need root, and are copied into the repo purely so they are
**recorded**. Without it, a whole tier of this machine's configuration existed
nowhere but on one SSD.

| File | Does |
|---|---|
| `sysctl.d/99-zram.conf` | `vm.swappiness=180`, `page-cluster=0` — tuned for compressed RAM swap |
| `sysctl.d/99-power.conf` | `kernel.nmi_watchdog=0` |
| `systemd/zram-generator.conf` | The zram device: half of RAM, zstd |
| `systemd/journald.conf.d/size.conf` | Caps the journal so it stops growing forever |
| `pacman.d/hooks/95-pacnew-warn.hook` | The `.pacnew` warning from [18-maintenance.md](18-maintenance.md) |
| `NetworkManager/conf.d/wifi-powersave.conf` | `wifi.powersave = 3` |

```sh
./system/apply.sh --diff     # show differences, change nothing
sudo ./system/apply.sh       # repo -> /etc
./system/apply.sh --pull     # /etc -> repo, after editing /etc directly
```

⚠ **`install.sh` deliberately does not apply these.** Writing to `/etc` as a side
effect of a dotfiles install is how you end up with a bootloader you did not ask
for. `system/` is always an explicit, separate step.

`system/README.md` also records the local deltas to files that are *owned by
their packages* and so cannot simply be copied — `/etc/mkinitcpio.conf`,
`/etc/default/grub`, `/etc/ly/config.ini`.

---

## Maintenance

Some of this now runs itself. See **[18-maintenance.md](18-maintenance.md)** for
the full routine; the commands:

```sh
yay -Syu                      # update everything, repo + AUR (this is the one you want)
sudo pacman -Syu              # repo packages only
sudo pacman -Rns $(pacman -Qtdq)   # remove orphaned dependencies
sudo pacdiff                  # merge any .pacnew files
```

**Runs automatically** (both enabled 2026-08-22):

| Timer | Does |
|---|---|
| `fstrim.timer` | Weekly TRIM on the NVMe SSD — keeps write performance from degrading |
| `paccache.timer` | Weekly prune of the package cache to the last 2 versions, so it stops growing forever |

**Warns automatically:** `/etc/pacman.d/hooks/95-pacnew-warn.hook` lists any
`.pacnew`/`.pacsave` file after every transaction. It only *warns* — merging is a
judgement call, and this machine's `/etc/pacman.d/mirrorlist` is hand-picked
while its `.pacnew` is the stock all-commented template, so blindly taking the
new version would leave you with no mirrors at all.

`timeshift` is installed for system snapshots.

**Arch-specific advice:** update regularly rather than rarely. Partial upgrades
(`pacman -Sy` without `-u`) break systems; always use `-Syu`. And read
[archlinux.org/news](https://archlinux.org/news/) before a big update — manual
intervention is occasionally required.

---

## Common diagnostics

```sh
# what went wrong this boot
journalctl -b -p err

# is anything failing?
systemctl --failed
systemctl --user --failed

# Hyprland's log for this session
cat /run/user/1000/hypr/*/hyprland.log

# hardware
lspci        # PCI devices
lsusb        # USB devices
hyprctl monitors
hyprctl devices

# resources
btop
df -h
dust ~/          # what's using disk space
```

---

**Next:** [13-sway-session.md](13-sway-session.md).
