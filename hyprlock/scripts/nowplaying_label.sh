#!/bin/bash
# Renders the lockscreen now-playing pill text.
# Kept out of hyprlock.conf because the ${#var} length syntax it needs
# contains '#', which hyprlock's config parser treats as a comment
# and silently truncates the line.

script="$(dirname "$0")/music.sh"

s="$("$script" --status)"
[ -z "$s" ] && exit 0

t="$("$script" --title)"
a="$("$script" --artist)"
[ ${#t} -gt 24 ] && t="${t:0:23}…"
[ ${#a} -gt 16 ] && a="${a:0:15}…"
echo -e "$s  $t — $a"
