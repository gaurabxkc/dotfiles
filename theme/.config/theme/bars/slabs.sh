# Slabs -- three detached surfaces that grow downward, not a bar.
#
# The other three profiles all describe the same shape: one full-width strip of
# pills, differing only in how many pills and how round. This one is a different
# topology. Three surfaces float clear of the screen edges with real gaps
# between them, each one a single slab with internal hairline rules rather than
# a row of separate capsules, and each grows downward on hover into a detail
# panel. At rest it shows only what is actually glanced at.
#
# QUICKSHELL ONLY, in the sense that only quickshell renders it as designed --
# see the legacy block at the bottom for what happens under waybar.
NAME="Slabs"

POSITION=top
HEIGHT=40
SPACING=10
BAR_BACKGROUND=transparent

# --- the slab axis -----------------------------------------------------------

# Gap from the top and side screen edges. This is the whole "floating" part:
# with EDGE_MARGIN=0 the slabs sit flush and the design collapses back into a
# segmented bar.
EDGE_MARGIN=12

SLAB_RADIUS=14
SLAB_PADDING="0 14"

# Vertical inset of the hairline between two sections of one slab. The rule is
# deliberately shorter than the slab is tall -- run it edge to edge and the slab
# reads as two slabs touching.
DIVIDER_INSET=9

# How far a slab may grow. Also sizes the bar window, which is HEIGHT +
# EDGE_MARGIN + REVEAL_MAX tall and masked down to the slabs themselves.
#
# Sized against the tallest panel, which is the status one: two slider rows, the
# link, four meters, the battery line and the shortcuts. At 260 it clipped the
# volume slider off the top -- and clipped SILENTLY, because a reveal is a
# clipped Item and the missing row simply was not there to notice.
REVEAL_MAX=360

# `|` is a divider, not a module. It is what lets a slab say "one surface,
# internal rules" instead of "separate pills" -- the notational difference
# between this profile and the flat lists below.
SLABS_LEFT=(launcher "|" workspaces)
SLABS_CENTER=(clock)
SLABS_RIGHT=(tray "|" status)

# A slab of its own, beside the left one, present only while something is
# playing. Its own rather than a section of SLABS_LEFT so the workspace ruler
# does not shift every time a track starts. Empty this list to drop it.
SLABS_MEDIA=(media)

# --- legacy axis -------------------------------------------------------------
#
# theme-set validates every bar profile for POSITION/HEIGHT/SPACING/
# BAR_BACKGROUND and the CAPSULE_* metrics, warns if a profile lists no
# MODULES_*, and generates waybar/config.jsonc + tokens/shape.css from them.
#
# Keeping them costs nothing and buys two things: theme-set needs no edit at
# all, and `theme-set --bar slabs` while waybar is still the live shell degrades
# to a plain-but-working waybar instead of a broken one. The lists below are the
# nearest waybar can get to the slab contents -- the launcher and workspaces
# together, the clock alone, the status cluster together.
CAPSULE_RADIUS=14
CAPSULE_MARGIN="4px 5px"
CAPSULE_PADDING="6px 14px"
WS_BUTTON_RADIUS=12

MODULES_LEFT=(group/distro-group hyprland/workspaces)
MODULES_CENTER=(clock)
# The touch dock leads the right-hand side, ahead of custom/osk. All three are
# invisible in laptop mode -- desk-touch-status and desk-osk-status print
# nothing unless the fold switch says tablet -- so listing them here costs a
# profile nothing until the screen is folded back. See modules/touch.jsonc.
MODULES_RIGHT=(custom/touch-float custom/touch-close
               custom/osk group/tray-group group/audio group/connections battery)
