#!/usr/bin/env bash
# Airplane-mode quick-toggle for swaync. Usage: airplane-toggle.sh {toggle|status}
blocked() { rfkill list | grep -q 'Soft blocked: yes'; }

case "$1" in
    status)
        blocked && echo true || echo false
        ;;
    *)
        blocked && rfkill unblock all || rfkill block all
        ;;
esac
