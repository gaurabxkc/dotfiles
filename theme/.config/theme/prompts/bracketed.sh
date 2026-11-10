# Bracketed -- every segment in brackets, not one glyph anywhere.
#
# The only profile here that assumes no Nerd Font: symbols become words, the
# caret is a plain '>', the whole line is ASCII. For scrollback that gets
# copied into an issue or a chat, and for the machines these dotfiles land on
# that have no patched font installed.
NAME="Bracketed"
PROMPT_TEMPLATE="starship-bracketed.toml"
TMUX_SHAPE="ascii"   # tmux status bar caps, see gen_tmux
