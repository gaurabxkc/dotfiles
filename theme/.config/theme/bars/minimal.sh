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
MODULES_RIGHT=(group/audio battery group/tray-group)

CAPSULE_RADIUS=14
CAPSULE_MARGIN="3px 4px"
CAPSULE_PADDING="4px 6px"
WS_BUTTON_RADIUS=10
