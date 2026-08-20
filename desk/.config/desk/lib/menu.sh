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
