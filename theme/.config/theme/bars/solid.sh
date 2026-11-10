# Solid -- one continuous opaque bar instead of floating capsules.
#
# The window itself is painted (BAR_BACKGROUND=surface), so the capsules drop
# their own background and their margins go to zero: the modules read as
# sections of a single bar rather than separate pills. Square corners throughout.
NAME="Solid"

POSITION=top
HEIGHT=34
SPACING=0
BAR_BACKGROUND=surface

MODULES_LEFT=(group/distro-group group/storage group/system custom/media)
MODULES_CENTER=(hyprland/workspaces)
# The touch dock leads the right-hand side, ahead of custom/osk. All three are
# invisible in laptop mode -- desk-touch-status and desk-osk-status print
# nothing unless the fold switch says tablet -- so listing them here costs a
# profile nothing until the screen is folded back. See modules/touch.jsonc.
MODULES_RIGHT=(custom/touch-float custom/touch-close
               custom/osk group/brightness group/audio group/connections battery clock group/tray-group custom/power)

CAPSULE_RADIUS=0
CAPSULE_MARGIN="0"
CAPSULE_PADDING="6px 10px"
WS_BUTTON_RADIUS=0
