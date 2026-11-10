# Minimal -- workspaces, clock, and the three things worth glancing at.
#
# Everything reachable another way is dropped: the app drawer is SUPER+Space,
# disk/memory/cpu are btop, brightness and network are in the desk menu. Shorter
# and tighter than capsules, so the bar takes less of the screen.
NAME="Minimal"

POSITION=top
HEIGHT=32
SPACING=4
BAR_BACKGROUND=transparent

MODULES_LEFT=(hyprland/workspaces)
MODULES_CENTER=(clock)
# The touch dock leads the right-hand side, ahead of custom/osk. All three are
# invisible in laptop mode -- desk-touch-status and desk-osk-status print
# nothing unless the fold switch says tablet -- so listing them here costs a
# profile nothing until the screen is folded back. See modules/touch.jsonc.
MODULES_RIGHT=(custom/touch-float custom/touch-close
               custom/osk group/audio battery group/tray-group)

CAPSULE_RADIUS=14
CAPSULE_MARGIN="3px 4px"
CAPSULE_PADDING="4px 6px"
WS_BUTTON_RADIUS=10
