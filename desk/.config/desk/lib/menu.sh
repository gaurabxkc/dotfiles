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
# The picker is the Quickshell shell's (stage 5, docs/21). qs-dmenu takes
# rofi's dmenu flags and falls back to rofi itself if the shell is down, so
# going back to rofi is setting DMENU=rofi.
DMENU=${DMENU:-$HOME/.config/quickshell/bin/qs-dmenu}

menu() {
    local prompt="$1" entries="$2"; shift 2
    printf '%s\n' "$entries" | "$DMENU" -dmenu -i -p "$prompt" -no-custom "$@"
}

# ask <prompt> -- free text, so -no-custom must NOT be set here.
ask() { "$DMENU" -dmenu -p "$1" -lines 0 < /dev/null; }

# getpass <prompt>
getpass() { "$DMENU" -dmenu -password -p "$1" -lines 0 < /dev/null; }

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
# The key is RIGHT-aligned against the far edge of the row, not parked at a
# fixed column after the label -- otherwise it lands in the middle of a 660px
# panel with a third of the width empty beyond it.
#
# ROW_COLS is derived from the rofi theme rather than guessed. The window is
# 660px, the listview takes 10px either side and the element another 12px, so
# 616px of text. Iosevka at 12pt advances half an em -- 8px -- giving 77
# columns; the glyph and its two spaces eat about four, and a couple are left
# spare so nothing touches the border. Change the theme's width and this is the
# one number to move.
#
# Alignment holds because every row is one glyph plus two spaces: whatever width
# that glyph renders at, it is identical on every line, so the columns after it
# stay square even though Nerd Font icons are not one cell wide.
#
# The case arms in the menus glob on the label (*Theme*), so the appended column
# does not affect dispatch.
# The three launcher profiles are different shapes, and the desk menus inherit
# whichever one is active -- so the key column has to be derived per profile
# rather than tuned for the one that happened to be set.
#
#   spotlight  660px, 1 column, monospace   -> right-aligned column, 71 cols
#   squared    480px, 1 column, monospace   -> same, but only ~50 fit
#   grid       880px, 5 columns x 3 lines,  -> no column exists to right-align
#              elements stacked vertically     into; a ~20 char cell holds the
#                                              label and little else
#
# Grid therefore appends a compact key inline, and drops it on any row where the
# pair would overflow the cell and elide. Showing nothing beats showing
# "Wallpaper SUPER+SHI...".
#
# Widths come from theme/templates/rofi-*.rasi: window width, less the listview
# and element padding either side, over Iosevka's half-em advance at 12pt (8px).
_launcher_profile() {
    sed -n 's/^LAUNCHER=//p' "$HOME/.config/theme/state" 2>/dev/null
}

_row_mode() {
    case "$(_launcher_profile)" in
        squared) printf 'column 50\n' ;;
        grid)    printf 'compact 20\n' ;;
        *)       printf 'column 71\n' ;;
    esac
}

LABEL_COLS=${LABEL_COLS:-20}

entry() {
    local key="" mode cols
    [[ -n ${3-} ]] && key=$(keyfor "$3")

    if [[ -z $key ]]; then
        printf '%s  %s\n' "$1" "$2"
        return
    fi

    read -r mode cols <<<"$(_row_mode)"
    [[ -n ${ROW_COLS-} ]] && cols=$ROW_COLS

    if [[ $mode == compact ]]; then
        # No spaces around the plus: every character counts in a grid cell.
        local short=${key// /}
        if (( ${#2} + ${#short} + 1 <= cols )); then
            printf '%s  %s %s\n' "$1" "$2" "$short"
        else
            printf '%s  %s\n' "$1" "$2"
        fi
        return
    fi

    printf '%s  %-*s%*s\n' "$1" "$LABEL_COLS" "$2" "$((cols - LABEL_COLS))" "$key"
}
