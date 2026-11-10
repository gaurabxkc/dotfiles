# Context -- silent at home, loud when you are somewhere that can bite.
#
# Differs from the others by what it shows rather than how it is drawn: the
# right side carries only the things that change what a command does to
# something other than this machine -- ssh host, kubernetes cluster, docker
# context, AWS profile, nix shell, direnv. All gated, so a normal local shell
# shows a plain path-and-git prompt and nothing else.
NAME="Context"
PROMPT_TEMPLATE="starship-context.toml"
TMUX_SHAPE="flat"   # tmux status bar caps, see gen_tmux
