# Tokyo -- after starship's tokyo-night preset.
#
# Opens on a ░▒▓ dither ramp so the bar fades up out of the background instead of
# starting on a hard edge, and joins its segments with the round  cap rather
# than the  chevron -- a stack of overlapping lozenges, not a row of arrows.
# The colours descend rather than sweep, so the far end dissolves into the
# terminal. Wants a Nerd Font.
NAME="Tokyo"
PROMPT_TEMPLATE="starship-tokyo.toml"
TMUX_SHAPE="fade"   # tmux status bar caps, see gen_tmux
