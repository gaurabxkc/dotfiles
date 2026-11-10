# Rule -- one line, split, with a rule holding the two halves apart.
#
# Where you are on the left, what you are working with on the right, pushed
# flush to the terminal edge by $fill. The rule between them ties the line
# together instead of leaving a lake of dead space in the middle, and it makes
# the window width obvious without drawing a frame around everything.
NAME="Rule"
PROMPT_TEMPLATE="starship-rule.toml"
TMUX_SHAPE="flat"   # tmux status bar caps, see gen_tmux
