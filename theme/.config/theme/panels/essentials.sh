# Essentials -- toggles and volume, nothing else.
#
# Keeps the two things the panel is actually opened for -- flipping wifi or
# bluetooth, and nudging the volume -- and drops the media player, the
# brightness slider and the utility grid, which all have better homes (the bar's
# media capsule, the brightness keys, the desk menu).
NAME="Essentials"
PANEL_POSITION=right
PANEL_WIDTH=340
NOTIFICATION_WIDTH=380
PANEL_WIDGETS=(
    title
    dnd
    "buttons-grid#toggles"
    volume
    notifications
)
