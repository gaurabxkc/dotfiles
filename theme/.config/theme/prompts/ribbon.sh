# Ribbon -- one filled band all the way across the terminal.
#
# $fill is given a background instead of a rule glyph, so the band runs from
# column zero to the last column with the left group at one end and the versions
# and clock at the other. Coloured text on a single band, not coloured blocks:
# a status bar, with the prompt underneath. Wants a Nerd Font.
NAME="Ribbon"
PROMPT_TEMPLATE="starship-ribbon.toml"
TMUX_SHAPE="round"   # tmux status bar caps, see gen_tmux
