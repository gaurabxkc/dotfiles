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

There's also a NetShare proxy integration: if `/tmp/ns_proxy` exists, both
`.zshrc` and `hypr/scripts/launch_brave.sh` source it, so proxy
settings reach the shell and the browser.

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

## The config repo

`~/.config` is itself a git repository — 16 commits, and **no remote configured**.

```sh
cd ~/.config
git status
git log --oneline
git diff
git checkout -- <file>     # undo changes to one file
```

Since everything lives here, `git diff` after a session of tinkering tells you
exactly what you changed, and `git checkout` undoes it.

### The whitelist gitignore

This is unusual and **will surprise you**. `~/.config` holds roughly 4.6 GB of
browser and Electron caches, so instead of ignoring bad things, the `.gitignore`
ignores **everything** and then re-allows specific directories:

```gitignore
# Whitelist approach: ~/.config holds 4.6G of browser/Electron caches, so ignore
# everything by default and explicitly un-ignore the config dirs worth tracking.

*

!theme/
!theme/**
!hypr/
!hypr/**
!waybar/
!waybar/**
…
```

**Consequence: a new config directory you create is invisible to git** until you
add a `!newdir/` + `!newdir/**` pair. `git status` won't even list it as
untracked. If you add something you want tracked, edit `.gitignore` first.

Currently whitelisted: `docs` `theme` `hypr` `waybar` `swaync` `sway` `hyprlock`
`ghostty` `wezterm` `rofi` `gtk-3.0` `gtk-4.0` `xsettingsd` `Kvantum`
`qt5ct` `qt6ct` `btop` `fastfetch`, plus `README.md`.

Deliberately excluded, each for a reason:

| Path | Why |
|---|---|
| `nvim/` | Its own git repo, versioned independently |
| `ghostty/shaders` | Also a cloned repo — git would stage it as a submodule pointer with no `.gitmodules` |
| `hyprlock/wallpapers/` | 38 MB of images |
| `theme/state`, `theme/generated/` | Runtime state, rewritten on every switch |
| `**/*.log`, `**/cache/`, `**/__pycache__/` | Build output and noise |

### Current repo state

Worth knowing, since these are things a fresh clone would lose:

- **No remote.** Nothing is backed up anywhere off this machine.
- **About 30 files are modified and uncommitted.**
- **Several files are untracked**, including
  `hypr/modules/waybar-special-fullscreen.lua`, which `hyprland.lua` requires —
  so a fresh clone would **fail to start Hyprland**. Full list in
  [15-gotchas](15-gotchas-and-known-issues.md#uncommitted-work).

If you want a backup:

```sh
cd ~/.config
git add -A && git commit -m "Snapshot"
git remote add origin git@github.com:you/dotfiles.git
git push -u origin main
```

⚠ **Before pushing anywhere public**, check what's included. `rclone.conf`
contains an OAuth token and `spotify-player/app.toml` contains a client ID —
neither is currently whitelisted, and both should stay that way.

---

## Maintenance

```sh
sudo pacman -Syu              # update everything (do this regularly on Arch)
yay -Syu                      # including AUR packages
sudo pacman -Rns $(pacman -Qtdq)   # remove orphaned dependencies
paccache -r                   # trim the package cache (pacman-contrib)
```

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
