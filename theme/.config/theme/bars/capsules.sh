# Capsules -- the bar this setup has always had, kept as the default profile.
#
# A transparent waybar window with each module floating in its own rounded
# capsule over the wallpaper. Every module the config knows about is present.
NAME="Capsules"

POSITION=top
HEIGHT=42
SPACING=6
BAR_BACKGROUND=transparent

MODULES_LEFT=(group/distro-group group/storage group/system custom/media)
MODULES_CENTER=(hyprland/workspaces)
MODULES_RIGHT=(group/brightness group/audio group/connections battery clock group/tray-group custom/power)

CAPSULE_RADIUS=20
CAPSULE_MARGIN="4px 5px"
CAPSULE_PADDING="6px 6px"
WS_BUTTON_RADIUS=16
