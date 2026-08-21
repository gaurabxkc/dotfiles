# Full -- the notification centre this setup has always had.
#
# Everything the panel can carry: the toggle grid, the media player, volume and
# brightness sliders, the utility grid, and the notification list under them.
NAME="Full"
PANEL_POSITION=right
PANEL_WIDTH=360
NOTIFICATION_WIDTH=380
PANEL_WIDGETS=(
    title
    dnd
    "buttons-grid#toggles"
    mpris
    volume
    backlight
    "buttons-grid#utils"
    notifications
)
