#!/usr/bin/env bash
# WiFi quick-toggle for swaync. Usage: wifi-toggle.sh {toggle|status}
case "$1" in
    status)
        [[ "$(nmcli radio wifi)" == "enabled" ]] && echo true || echo false
        ;;
    *)
        if [[ "$(nmcli radio wifi)" == "enabled" ]]; then
            nmcli radio wifi off
        else
            nmcli radio wifi on
        fi
        ;;
esac
