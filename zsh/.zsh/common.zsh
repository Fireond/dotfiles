# save history
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt appendhistory

# disable beep
unsetopt BEEP

# Make extra completions available before building the completion table.
typeset -U fpath
fpath=("$ZSH/plugins/zsh-completions/src" $fpath)
autoload -Uz compinit
compinit
source "$ZSH/plugins/fzf-tab/fzf-tab.plugin.zsh"
source "$ZSH/plugins/zsh-autosuggestions/zsh-autosuggestions.plugin.zsh"
source "$ZSH/plugins/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh"
source "$ZSH/plugins/zsh-vi-mode/zsh-vi-mode.plugin.zsh"

function a() {
	local tmp cwd
	tmp=$(mktemp -t "yazi-cwd.XXXXXX") || return
	yazi "$@" --cwd-file="$tmp"
	if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
		builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}

alias c='clear'
alias t='tmux'
alias vi='nvim'
alias vf='nvim $(fzf)'

alias ..='cd ..'
alias .2='cd ../..'
alias .3='cd ../../..'
alias .4='cd ../../../..'
alias .5='cd ../../../../..'

alias gcl='git clone'
alias gs='git status'
alias ga='git add'
alias gaa='git add --all'
alias gc='git commit'
alias gac='git commit -am'
alias gps='git push'
alias gpl='git pull'
alias upd='git pull; git add --all; git commit -m "update"; git push'
alias gitlog='git log --all --graph --pretty=format:"%Cred%h%Creset %C(bold blue)%an%Creset %s %Cgreen(%cr) %Creset" --abbrev-commit'
alias gsi='git submodule init'
alias gsu='git submodule update --recursive --remote'

alias szsh='source ~/.zshrc'
alias czsh='nvim ~/.zshrc'
alias cbash='nvim ~/.bashrc'
alias sbash='source ~/.bashrc'
