#!/bin/sh
# "Locking soon" dim.
#
# The old inline `brightnessctl -s set 20%-` subtracts 20% of *max*, so at any
# level below 20% it clamps to 0 and the screen goes black. This dims relative
# to the *current* level instead, with a floor, so a screen that is already dim
# just gets a bit dimmer and stays readable.

CLASS=backlight
FRACTION=50    # dim to this % of the CURRENT level
FLOOR_PCT=5    # ...but never below this % of max

max=$(brightnessctl -c "$CLASS" m)
cur=$(brightnessctl -c "$CLASS" g)

floor=$(( max * FLOOR_PCT / 100 ))
[ "$floor" -lt 1 ] && floor=1

target=$(( cur * FRACTION / 100 ))
[ "$target" -lt "$floor" ] && target=$floor
[ "$target" -gt "$cur" ]   && target=$cur   # already at/below the floor: don't brighten

# Always -s, even when target == cur, so `brightnessctl -r` on resume restores
# this cycle's level rather than a stale one saved by an earlier cycle.
exec brightnessctl -c "$CLASS" -s set "$target"
