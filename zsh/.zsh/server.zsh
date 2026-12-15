# Load after the server's local initialization, including Conda.
typeset -g ZSH="${${(%):-%x}:A:h}"
typeset -U path
path=("$HOME/.local/bin" "$ZSH/tools/bin" $path)

# Older tmux panes can still advertise the eight-color screen entry.
if [[ -n $TMUX && $TERM == screen ]] && command infocmp tmux-256color >/dev/null 2>&1; then
  export TERM=tmux-256color
fi

source "$ZSH/common.zsh"

alias v='nvim'
alias l='eza -lh --icons=auto'
alias ls='eza -1 --icons=auto'
alias ll='eza -lha --icons=auto --sort=name --group-directories-first'
alias ld='eza -lhD --icons=auto'
alias lt='eza --icons=auto --tree'

eval "$(zoxide init zsh)"
export STARSHIP_CONFIG="${STARSHIP_CONFIG:-$ZSH/starship.toml}"
if ! (( $+functions[starship_zle-keymap-select] )); then
  eval "$(starship init zsh)"
fi
