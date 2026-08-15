#!/usr/bin/env bash
bat=$(upower -e | grep -m1 BAT)
[[ -n "$bat" ]] || exit 0
state=$(upower -i "$bat" | awk '/state:/{print $2}')
[[ "$state" == "discharging" ]] && systemctl suspend
exit 0
