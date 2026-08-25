# Cockpit -- rounded chips, and every reading behind one hover.
#
# What separates this from capsules is not the shape, it is what is on the bar
# and how much of it is hidden until asked for:
#
#   * numbers for workspaces, not the pac-man/ghost icon set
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

# Media sits left, beside the workspaces, because that is where the eye already
# is -- and because a now-playing chip that grows with the track title would
# push the whole right-hand cluster around every time the song changed.
MODULES_LEFT=(custom/logo "hyprland/workspaces#nums" "group/nowplaying")

# The clock, so the middle is not a hole between two clusters. It also shortens
# the right-hand row, which was seven chips.
MODULES_CENTER=(clock)

# group/sysmon replaces group/storage + group/system: four icons in two chips
# become one chip that opens.
MODULES_RIGHT=(privacy idle_inhibitor systemd-failed-units
               "group/sysmon" group/audio group/connections battery
               "group/tray-group")
