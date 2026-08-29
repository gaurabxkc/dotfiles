# Cockpit -- rounded chips, and every reading behind one hover.
#
# What separates this from capsules is not the shape, it is what is on the bar
# and how much of it is hidden until asked for:
#
#   * per-workspace numbers and app icons, not the pac-man/ghost icon set --
#     script-driven (group/workspaces), see modules/workspace.jsonc
#   * now playing on the LEFT, with real album art
#   * ONE system chip -- CPU on the face, memory / temperature / disk on hover --
#     instead of two always-visible pairs of icons
#   * privacy, idle inhibitor and failed units, none of which the other profiles
#     carry, and each of which shows itself only when it has something to say
#   * no app drawer; the Arch mark opens the power menu, so there is no
#     custom/power on the right either
NAME="Cockpit"

POSITION=top
HEIGHT=38
SPACING=2
BAR_BACKGROUND=transparent

CAPSULE_RADIUS=12
CAPSULE_MARGIN="3px 4px"
CAPSULE_PADDING="4px 10px"
WS_BUTTON_RADIUS=9

# A gap between the bar and whatever tiles under it. Optional key: theme-set
# defaults it to 0, so the three capsule profiles emit the same config they
# always did without having to declare it.
BAR_MARGIN_BOTTOM=2

MODULES_LEFT=(custom/logo "group/workspaces")

# Now playing and the clock, as a centred pair. The track text is deliberately
# truncated hard (see mpris in modules/media.jsonc): the two are centred as one
# group, so a title free to grow would slide the clock off centre on every track
# change.
MODULES_CENTER=("group/nowplaying" clock)

# group/sysmon replaces group/storage + group/system: four icons in two chips
# become one chip that opens.
MODULES_RIGHT=(privacy idle_inhibitor systemd-failed-units custom/doctor
               "group/sysmon" group/brightness group/audio group/connections
               battery "group/tray-group")
