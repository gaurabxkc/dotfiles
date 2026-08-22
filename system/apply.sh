#!/usr/bin/env bash
# apply.sh -- move the /etc layer between this repo and the running system.
#
#   sudo ./system/apply.sh          repo -> /etc   (diffs first, asks nothing it
#                                                   has not shown you)
#        ./system/apply.sh --pull   /etc -> repo   (re-sync after editing /etc)
#        ./system/apply.sh --diff   show differences only, change nothing
#
# Separate from install.sh on purpose: a dotfiles installer that writes to /etc
# as a side effect is how you end up with a bootloader you did not ask for.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$HERE/etc"
MODE=push
case "${1-}" in
  --pull) MODE=pull ;;
  --diff) MODE=diff ;;
  "")     MODE=push ;;
  *) echo "usage: apply.sh [--pull|--diff]" >&2; exit 2 ;;
esac

[[ $MODE == push && $EUID -ne 0 ]] && { echo "apply.sh: needs root to write /etc (try: sudo $0)" >&2; exit 1; }

changed=0
while read -r rel; do
  repo="$SRC/$rel"; live="/etc/$rel"
  if [[ ! -e $live ]]; then
    echo "  new     /etc/$rel"; changed=1
    [[ $MODE == push ]] && { install -Dm644 "$repo" "$live" && echo "          installed"; }
    continue
  fi
  if cmp -s "$repo" "$live"; then
    echo "  same    /etc/$rel"
  else
    echo "  DIFFERS /etc/$rel"; changed=1
    diff -u "$live" "$repo" | sed 's/^/          /' | head -20
    case $MODE in
      push) install -Dm644 "$repo" "$live" && echo "          repo -> /etc" ;;
      pull) install -Dm644 "$live" "$repo" && echo "          /etc -> repo" ;;
    esac
  fi
done < <(cd "$SRC" && find . -type f -printf '%P\n' | sort)

(( changed )) || echo "  nothing to do -- repo and /etc agree"
