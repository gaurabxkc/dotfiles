# menu.sh -- shared rofi helpers for the desk-* tools. Source, don't execute.
#
# Every desk tool talks to the user through these five functions, so all the
# menus look and behave identically and there is one place to change that.
# rofi is already the picker everywhere else in this setup (SUPER+Space
# launcher, the cliphist picker, powermenu.sh), so it is what these reuse.

BACK="←  Back"

# menu <prompt> <entries> [extra rofi args...]
#
# -no-custom is deliberate, copied from powermenu.sh: without it a stray Enter
# on typed text returns that text, which then falls through every case arm
# unmatched and the script exits having silently done nothing.
menu() {
    local prompt="$1" entries="$2"; shift 2
    printf '%s\n' "$entries" | rofi -dmenu -i -p "$prompt" -no-custom "$@"
}

# ask <prompt> -- free text, so -no-custom must NOT be set here.
ask() { rofi -dmenu -p "$1" -lines 0; }

# getpass <prompt>
getpass() { rofi -dmenu -password -p "$1" -lines 0; }

# confirm <question> -- returns 0 on Yes. Defaults to No: the cursor starts on
# the first entry, so the destructive answer is never one blind Enter away.
confirm() {
    local a
    a=$(menu "$1" "No
Yes") || return 1
    [[ $a == Yes ]]
}

# note <title> [body] -- swaync is running, so this is the feedback channel for
# anything that happens after the menu has already closed.
note() {
    command -v notify-send >/dev/null || return 0
    notify-send -a desk "$1" "${2-}"
}

# run_term <command...> -- for anything that streams output worth reading.
run_term() { setsid ghostty -e "$@" >/dev/null 2>&1 & }

# ---------------------------------------------------------------- keybinds --
#
# The right-hand column of every menu row: the keybind that reaches the same
# place without opening the menu. The menu is where you go when you have
# forgotten the shortcut, so it is the one place worth printing it.
#
# Read out of hypr/modules/binds.lua rather than written here, and that is the
# point. A list maintained separately drifts the moment a bind moves, and a hint
# that lies is worse than none -- it teaches the wrong key and you find out by
# pressing it. This parses the file Hyprland actually reads.
#
# `hyprctl binds` is no help: the config is Lua, so every bind reports as an
# opaque __lua handle with an arg index and the command is invisible.

_KEYMAP=""

# Flatten binds.lua into "KEY<TAB>COMMAND-BLOB" lines, once per process.
load_keymap() {
    [[ -n $_KEYMAP ]] && return 0
    local f="$HOME/.config/hypr/modules/binds.lua"
    [[ -r $f ]] || return 0
    _KEYMAP=$(gawk '
        BEGIN { RS = "hl\\.bind\\(" }
        NR == 1 {
            split($0, lines, "\n")
            for (i in lines) {
                if (lines[i] ~ /local[ \t]+mainMod[ \t]*=/)   { main = lines[i];   sub(/[^"]*"/, "", main);   sub(/".*/, "", main) }
                if (lines[i] ~ /local[ \t]+secondMod[ \t]*=/) { second = lines[i]; sub(/[^"]*"/, "", second); sub(/".*/, "", second) }
            }
            next
        }
        {
            rec = $0; gsub(/\n/, " ", rec)
            ci = index(rec, ","); if (ci == 0) next
            key = substr(rec, 1, ci - 1); cmd = substr(rec, ci + 1)
            gsub(/mainMod/,   "\"" main   "\"", key)
            gsub(/secondMod/, "\"" second "\"", key)
            gsub(/\.\./, "", key); gsub(/"/, "", key)
            gsub(/^[ \t]+|[ \t]+$/, "", key); gsub(/[ \t]+/, " ", key)
            sub(/\)\).*$/, "", cmd); gsub(/[ \t]+/, " ", cmd)
            if (key != "" && cmd != "") print key "\t" cmd
        }
    ' "$f" 2>/dev/null)
}

# keyfor <substring of the bound command> -- "" when nothing is bound.
keyfor() {
    load_keymap
    [[ -n $_KEYMAP ]] || return 0
    printf '%s\n' "$_KEYMAP" | gawk -F'\t' -v pat="$1" 'index($2, pat) { print $1; exit }'
}

# entry <icon> <label> [command-substring]
#
# Pads the label to a fixed width so the keys line up in a column. Every row
# starts with exactly one glyph and two spaces, so whatever width that glyph
# renders at is the same for all of them and the column stays straight even
# though the icons are not one cell wide.
#
# The case arms in the menus glob on the label (*Theme*), so the suffix added
# here does not affect dispatch.
entry() {
    local key=""
    [[ -n ${3-} ]] && key=$(keyfor "$3")
    if [[ -n $key ]]; then
        printf '%s  %-20s%s\n' "$1" "$2" "$key"
    else
        printf '%s  %s\n' "$1" "$2"
    fi
}
