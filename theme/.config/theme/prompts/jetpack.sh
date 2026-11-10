# Jetpack -- a path and a caret, and everything else on the right.
#
# After the geometry and spaceship prompts. What you type always starts in the
# same column however much context there is, and because the right half is a
# real zsh RPROMPT, zsh erases it when the line is accepted -- so the
# scrollback keeps the commands and drops the status that was only useful
# while typing.
NAME="Jetpack"
PROMPT_TEMPLATE="starship-jetpack.toml"
TMUX_SHAPE="flat"   # tmux status bar caps, see gen_tmux
