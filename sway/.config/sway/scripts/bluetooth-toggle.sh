#!/usr/bin/env bash
# Bluetooth quick-toggle for swaync. Usage: bluetooth-toggle.sh {toggle|status}
blocked() { rfkill list bluetooth | grep -q 'Soft blocked: yes'; }

case "$1" in
    status)
        blocked && echo false || echo true
        ;;
    *)
        blocked && rfkill unblock bluetooth || rfkill block bluetooth
        ;;
esac
