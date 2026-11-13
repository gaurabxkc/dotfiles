#!/usr/bin/env bash
# install.sh -- bare Arch to this desktop, in one command.
#
# The point of this script is not convenience, it is *proof*: everything this
# setup needs is either in this repo or named in packages/. If something works
# on the running machine but is missing here, this script is the thing that
# catches it -- run it on a fresh box (or with --dry-run) and the gaps show up
# as errors rather than as a mystery six months from now.
#
# Idempotent by construction. Every step either checks first or uses a flag
# that makes re-running a no-op (`pacman --needed`, `stow --restow`, `git clone`
# only when the directory is absent). Re-run it after any change; that is the
# intended workflow, not an edge case.
#
#   ./install.sh --dry-run     print every action, change nothing
#   ./install.sh               do it
#   ./install.sh --no-packages skip pacman/AUR, just stow + services
#
set -uo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY=0; DO_PACKAGES=1; FAILED=0

for arg in "$@"; do
  case "$arg" in
    --dry-run)     DRY=1 ;;
    --no-packages) DO_PACKAGES=0 ;;
    -h|--help)     sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "install.sh: unknown option: $arg" >&2; exit 2 ;;
  esac
done

# ---------------------------------------------------------------- output ----
c_ok=$'\033[32m'; c_warn=$'\033[33m'; c_err=$'\033[31m'; c_dim=$'\033[2m'; c_off=$'\033[0m'
ok()   { printf '%s  ok%s   %s\n'   "$c_ok"   "$c_off" "$*"; }
warn() { printf '%s warn%s  %s\n'   "$c_warn" "$c_off" "$*"; }
err()  { printf '%s fail%s  %s\n'   "$c_err"  "$c_off" "$*"; FAILED=1; }
step() { printf '\n%s==>%s %s\n'    "$c_dim"  "$c_off" "$*"; }
run()  { if (( DRY )); then printf '%s      would run:%s %s\n' "$c_dim" "$c_off" "$*"; else "$@"; fi; }

# Strip comments and blanks from a manifest.
manifest() { sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$1"; }

(( DRY )) && printf '%s-- dry run: nothing will be changed --%s\n' "$c_dim" "$c_off"

# ------------------------------------------------------------ 0. sanity ----
step "Checking prerequisites"
[[ -f /etc/arch-release ]] || warn "not Arch -- pacman steps will fail"
if [[ $EUID -eq 0 ]]; then err "do not run this as root; it stows into \$HOME"; exit 1; fi
for bin in pacman git; do
  command -v "$bin" >/dev/null || { err "missing required command: $bin"; exit 1; }
done
ok "running as $USER, dotfiles at $DOTFILES"

# ---------------------------------------------------------- 1. packages ----
if (( DO_PACKAGES )); then
  step "Official repo packages"
  if [[ -r $DOTFILES/packages/pacman.txt ]]; then
    n=$(manifest "$DOTFILES/packages/pacman.txt" | wc -l)
    if (( DRY )); then
      missing=$(manifest "$DOTFILES/packages/pacman.txt" | while read -r p; do
        pacman -Qq "$p" &>/dev/null || echo "$p"; done | tr '\n' ' ')
      ok "$n listed; not currently installed: ${missing:-none}"
    else
      manifest "$DOTFILES/packages/pacman.txt" | sudo pacman -S --needed --noconfirm - \
        && ok "$n packages present" || err "pacman failed"
    fi
  else
    err "packages/pacman.txt missing"
  fi

  step "AUR helper"
  if command -v yay >/dev/null; then
    ok "yay already installed"
  else
    warn "yay missing -- bootstrapping from AUR"
    run sudo pacman -S --needed --noconfirm git base-devel
    tmp=$(mktemp -d)
    run git clone https://aur.archlinux.org/yay.git "$tmp/yay"
    run bash -c "cd '$tmp/yay' && makepkg -si --noconfirm"
    run rm -rf "$tmp"
  fi

  step "AUR packages"
  if [[ -r $DOTFILES/packages/aur.txt ]]; then
    # yay is skipped: by now it exists, and asking yay to install yay is a loop.
    pkgs=$(manifest "$DOTFILES/packages/aur.txt" | grep -vx yay | tr '\n' ' ')
    if (( DRY )); then
      missing=$(for p in $pkgs; do pacman -Qq "$p" &>/dev/null || echo "$p"; done | tr '\n' ' ')
      ok "$(wc -w <<<"$pkgs") listed; not currently installed: ${missing:-none}"
    else
      # shellcheck disable=SC2086
      yay -S --needed --noconfirm $pkgs && ok "AUR packages present" || err "yay failed"
    fi
  else
    err "packages/aur.txt missing"
  fi
else
  step "Packages"; warn "skipped (--no-packages)"
fi

# ------------------------------------------------------ 2. cloned repos ----
step "Unpackaged git repositories"
if [[ -r $DOTFILES/packages/repos.txt ]]; then
  while read -r dest url; do
    [[ -z ${dest:-} || -z ${url:-} ]] && continue
    dest="${dest/#\~/$HOME}"
    if [[ -d $dest/.git ]]; then
      ok "already cloned: ${dest/#$HOME/\~}"
    else
      run git clone --depth 1 "$url" "$dest" && ok "cloned ${dest/#$HOME/\~}"
    fi
  done < <(manifest "$DOTFILES/packages/repos.txt")
else
  err "packages/repos.txt missing"
fi

# ------------------------------------------------------------- 3. stow ----
step "Linking dotfiles with stow"
if ! command -v stow >/dev/null; then
  err "stow not installed (it is in packages/pacman.txt -- run without --no-packages)"
else
  # Every top-level directory is a stow package except the repo's own metadata.
  # `system` is excluded too and is NOT a stow package -- it mirrors /etc, and
  # stowing it would link system/etc/... into ~/etc/... See system/README.md.
  mapfile -t PKGS < <(find "$DOTFILES" -mindepth 1 -maxdepth 1 -type d \
      -not -name '.git' -not -name 'docs' -not -name 'packages' -not -name 'system' \
      -printf '%f\n' | sort)
  for p in "${PKGS[@]}"; do
    if (( DRY )); then
      # --restow always narrates an UNLINK/LINK pair for links that already
      # point where they should; that is bookkeeping, not a change. Only real
      # conflicts (a non-symlink already sitting on a target) matter here.
      if out=$(stow -n -v --dir="$DOTFILES" --target="$HOME" --restow "$p" 2>&1); then
        # "existing target is neither" was stow's OLD wording; 2.4.1 says
        # "cannot stow ... since neither a link nor a directory". This grep had
        # stopped matching, so --dry-run reported every package clean no matter
        # what was in the way. Found by desk-doctor, which had inherited the
        # same stale pattern.
        if grep -q 'would cause conflicts' <<<"$out"; then
          err "$p -- conflict: $(grep 'cannot stow' <<<"$out" | tr '\n' ' ')"
        else
          ok "$p"
        fi
      else
        err "$p -- $(tr '\n' ' ' <<<"$out")"
      fi
    else
      if stow --dir="$DOTFILES" --target="$HOME" --restow "$p" 2>/tmp/stow.err; then
        ok "$p"
      else
        err "$p -- $(tr '\n' ' ' </tmp/stow.err)"
      fi
    fi
  done
fi

# The brightness slider is a waybar cffi module compiled from source; the .so
# is gitignored, so a fresh clone has no slider until this builds it. make is a
# no-op when the .so is already newer than the .c.
if [[ -f $HOME/.config/waybar/cffi/Makefile ]]; then
  run make -s -C "$HOME/.config/waybar/cffi" \
    && ok "brightness slider built" || warn "brightness slider build failed -- run make -C ~/.config/waybar/cffi"
fi

# --------------------------------------------------------- 4. services ----
step "System services and timers"
# Only what this desktop actually needs. Everything else is left to the user;
# an installer that silently enables daemons is how a system gets slow.
SYS_ENABLE=(bluetooth.service NetworkManager.service power-profiles-daemon.service
            ufw.service systemd-timesyncd.service fstrim.timer paccache.timer)
for u in "${SYS_ENABLE[@]}"; do
  if systemctl is-enabled "$u" &>/dev/null; then
    ok "$u already enabled"
  else
    run sudo systemctl enable "$u" && ok "enabled $u"
  fi
done
# User units. These are the daemons the compositor used to start by hand from
# autostart.lua, which left them owned by nothing: orphaned at logout, and
# duplicated the moment anything enabled the unit that already existed for them.
# Enabled here so graphical-session.target owns their lifetime, and so the
# intended state is recorded rather than living only as a symlink on one laptop.
USER_ENABLE=(hypridle.service cliphist-text.service cliphist-image.service desk-doctor.service
             power-osd.service easyeffects.service ee-preset-follow.service
             quickshell.service bt-agent.service)
for u in "${USER_ENABLE[@]}"; do
  if systemctl --user is-enabled "$u" &>/dev/null; then
    ok "$u already enabled (user)"
  else
    run systemctl --user enable "$u" && ok "enabled $u (user)"
  fi
done

# Masked, not merely disabled. cliphist.service ships with cliphist and its
# vendor preset is `enabled`, so a `systemctl preset-all` or a package update
# reapplying presets would start it -- and it runs a single untyped
# `wl-paste --watch`, which takes only the offer's preferred type. That would
# add a third watcher AND be the one that silently drops images. The two typed
# units above replace it. Masking is recorded here rather than left as a bare
# symlink in ~/.config/systemd/user, which is how the swaync mask survived five
# days past its reason.
# gammastep.service joins it for the same reason. hypr/scripts/nightlight.sh is
# the deliberate single owner -- three callers route through it, and it passes a
# fixed -t temperature and a location. The unit's ExecStart is a bare
# `gammastep`, so it would use sun-position defaults instead, and two clients
# would fight over one gamma ramp. Worse, nightlight.sh's stop() is
# `pkill -x gammastep`: with the unit running that kill trips Restart=on-failure
# straight into start-limit-hit, which is the polkit failure 75c7658 fixed,
# verbatim. Its preset is `enabled`.
# swaync.service joins them since the Quickshell shell took over notifications
# (docs/21, stage 4). swaync answers org.freedesktop.Notifications on D-Bus
# activation, so whichever daemon asks first wins the name and the other
# cannot recover. quickshell/.local/share/dbus-1/services/ points activation at
# quickshell.service, and the mask stops anything else waking swaync. Going
# back to swaync is: unmask it and delete that override.
USER_MASK=(cliphist.service gammastep.service swaync.service)
for u in "${USER_MASK[@]}"; do
  if [[ $(systemctl --user is-enabled "$u" 2>/dev/null) == masked ]]; then
    ok "$u already masked (user)"
  else
    run systemctl --user mask "$u" && ok "masked $u (user)"
  fi
done

# Pure boot tax: holds network-online.target for a link this desktop never
# blocks on. Explicitly disabled rather than left to chance.
if systemctl is-enabled NetworkManager-wait-online.service &>/dev/null; then
  run sudo systemctl disable NetworkManager-wait-online.service && ok "disabled NetworkManager-wait-online"
else
  ok "NetworkManager-wait-online already disabled"
fi

# ------------------------------------------------------------ 5. theme ----
step "Seeding generated theme files"
# theme-set writes the colour half of ~15 configs (waybar tokens, hypr colours,
# starship, btop, gtk, rofi, ghostty...). Those outputs are NOT all tracked, so
# a fresh clone has structure but no palette until this runs once.
if [[ -x $HOME/.config/theme/bin/theme-set ]]; then
  # Same parse theme-set itself uses (state_value THEME), so the two can never
  # drift: the state file is KEY=VALUE, not a bare theme name.
  current=$(sed -n 's/^THEME=//p' "$HOME/.config/theme/state" 2>/dev/null | head -1)
  run "$HOME/.config/theme/bin/theme-set" "${current:-tokyo-night}" \
    && ok "theme seeded (${current:-tokyo-night})" || warn "theme-set failed -- run it by hand"
else
  warn "theme-set not found -- stow step may not have run yet"
fi

# ----------------------------------------------------------- 6. summary ----
step "Summary"
if (( FAILED )); then
  err "finished with errors -- see above"
  exit 1
else
  ok "everything in place"
  (( DRY )) && printf '%s      (dry run -- nothing was changed)%s\n' "$c_dim" "$c_off"
fi
