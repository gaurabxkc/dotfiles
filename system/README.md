# system/ — the `/etc` layer

Everything else in this repo is stowed into `$HOME`. These files are not: they
live in `/etc`, need root, and are copied here purely so they are **recorded**.
Without this directory the machine had a whole tier of configuration that
existed nowhere but on one SSD — zram sizing, swap tuning, the journal cap, the
Wi-Fi powersave policy.

`install.sh` deliberately does not apply these. Writing to `/etc` as a side
effect of a dotfiles install is how you end up with a bootloader you did not
ask for. Apply them with `sudo ./system/apply.sh`, which diffs before copying
and touches nothing you have not looked at.

## What is here

| File | Does |
|---|---|
| `sysctl.d/99-zram.conf` | `vm.swappiness=180`, `page-cluster=0` — tuned for compressed RAM swap, not disk |
| `sysctl.d/99-power.conf` | `kernel.nmi_watchdog=0` |
| `systemd/zram-generator.conf` | zram device: `ram / 2`, zstd |
| `systemd/journald.conf.d/size.conf` | caps the journal so it stops growing forever |
| `pacman.d/hooks/95-pacnew-warn.hook` | prints any `.pacnew`/`.pacsave` after every transaction |
| `NetworkManager/conf.d/wifi-powersave.conf` | `wifi.powersave = 3` |

## Not copied here, but locally modified

Two files are owned by their packages, so they get `.pacnew` on upgrade and
copying them wholesale would fight that. The local deltas, for the record:

**`/etc/mkinitcpio.conf`** — `systemd`-based hooks rather than the busybox default:

```
HOOKS=(base systemd autodetect microcode modconf kms keyboard sd-vconsole block filesystems fsck)
```

**`/etc/default/grub`** — quiet, fast, no recovery entry:

```
GRUB_TIMEOUT=1
GRUB_TIMEOUT_STYLE=hidden
GRUB_CMDLINE_LINUX_DEFAULT="loglevel=3 quiet pcie_aspm.policy=powersave"
GRUB_DISABLE_RECOVERY=true
```

**`/etc/ly/config.ini`** — autologin, so there is no login prompt:

```
auto_login_user = gaurab
auto_login_session = Hyprland
```

That last one has a consequence worth knowing: `ly` execs Hyprland directly
rather than through `uwsm`, so nothing in the session is a child of the systemd
user manager, and `environment.d` is parsed but never handed to anything. That
is why `hypr/modules/env.lua` reads `environment.d` itself. See
[../docs/01-boot-and-session.md](../docs/01-boot-and-session.md).

## Keeping it current

These are copies, so they go stale. Re-sync before committing:

```sh
./system/apply.sh --pull    # copy /etc -> repo, showing what changed
```
