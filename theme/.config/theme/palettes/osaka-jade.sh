# Osaka Jade -- https://github.com/basecamp/omarchy/tree/master/themes/osaka-jade
# Ported from omarchy's colors.toml, one token at a time.
#
# Two deliberate departures from that file:
#   YELLOW uses bright_yellow #e5c736. Omarchy's `yellow` is #459451 -- a green,
#   which is fine as ANSI 3 but not as the semantic warning colour this token
#   feeds (waybar urgent, rofi urgent-color, btop's temp midpoint). The
#   terminal palettes keep #459451; see ghostty/themes/osaka-jade.
#   BG2/BG3 come from lighter_background and selection, so the four-step
#   background ladder stays monotonic instead of doubling up on the two
#   near-identical dark shades.
NAME="Osaka Jade"
BG0=0c1512; BG1=111c18; BG2=23372b; BG3=32473b
FG0=d6d5bc; FG1=c1c497; FG2=81b8a8; FG3=53685b
ACCENT=509475; ACCENT2=2dd5b7
RED=ff5345; ORANGE=a2734b; YELLOW=e5c736; GREEN=549e6a
CYAN=2dd5b7; BLUE=509475; MAGENTA=d2689c
BORDER_ACTIVE=509475; BORDER_INACTIVE=53685b
GHOSTTY="osaka-jade"; WEZTERM="Osaka Jade"
GTK="Everforest-Green-Dark"
KVANTUM="__fallback__:KvGnomeDark"
BTOP="__generate__"
BAT="__generate__"
NVIM="bamboo"
CLIAMP="osaka-jade"
