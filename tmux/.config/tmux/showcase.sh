#!/usr/bin/env bash
# showcase.sh -- build a "showcase" tmux session that lights up every part of
# the status bar: git branch + directory, split and zoomed windows, activity,
# and the program-named windows. Attach with: tmux attach -t showcase
set -euo pipefail

# Commands are typed into interactive shells rather than passed as the pane
# command: under `sh -c "x; exec zsh"` the program shares the shell's process
# group, so tmux names the window "zsh" instead of after the program.
run() { tmux send-keys -t "$1" "$2" Enter; }

s=showcase
tmux has-session -t "$s" 2>/dev/null && tmux kill-session -t "$s"

# 1: nvim inside the dotfiles repo -> git branch + directory on the right
tmux new-session -d -s "$s" -c ~/dotfiles
run "$s:1" "nvim README.md"

# 2: a split window -> pane count flag
tmux new-window -t "$s" -c ~/dotfiles
run "$(tmux split-window -h -t "$s" -c ~/dotfiles -P -F '#{pane_id}')" "git log --oneline --graph -15"

# 3: btop
tmux new-window -t "$s" -c ~
run "$s:3" btop

# 4: yazi
tmux new-window -t "$s" -c ~/Documents
run "$s:4" yazi

# 5: a zoomed split -> zoom flag
tmux new-window -t "$s" -c ~
tmux split-window -v -t "$s" -c ~
tmux resize-pane -Z -t "$s"

# 6: prints every few seconds -> activity highlight while you are elsewhere
tmux new-window -t "$s" -c ~
run "$s:6" "while :; do date '+tick %T'; sleep 4; done"
tmux rename-window -t "$s:6" logs
tmux set -w -t "$s:6" monitor-activity on

tmux select-window -t "$s:1"
echo "ready: tmux attach -t $s"
