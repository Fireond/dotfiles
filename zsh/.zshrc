# save history
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt appendhistory

# disable beep
unsetopt BEEP

### --- Plugins --- ###
export ZSH=$HOME/.zsh
autoload -U compinit; compinit
source $ZSH/plugins/fzf-tab/fzf-tab.plugin.zsh
source $ZSH/plugins/zsh-autosuggestions/zsh-autosuggestions.plugin.zsh
source $ZSH/plugins/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh
source $ZSH/plugins/zsh-vi-mode/zsh-vi-mode.plugin.zsh
fpath=($ZSH/plugins/zsh-completions/src $fpath)

function a() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
		builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}


### --- Alias --- ###
if [[ "$OSTYPE" == "darwin"* ]]; then
  pdfviewer="sioyek"
  alias ld='learn ddl'
  alias proxy='export https_proxy=http://127.0.0.1:7890 http_proxy=http://127.0.0.1:7890 all_proxy=socks5://127.0.0.1:7890'
  alias unproxy='unset all_proxy'
  alias disablesleep='sudo pmset -a disablesleep 1'
  alias enablesleep='sudo pmset -a disablesleep 0'
  alias op='open .'
  alias tt='toggle_alacritty_opacity'
  alias bs='brew search'
  alias bi='brew install'
  alias skim='/Applications/Skim.app/Contents/MacOS/Skim'
  alias cala='nvim ~/.config/alacritty/alacritty.yml'
  alias cyabai='nvim ~/.config/yabai/yabairc'
  alias cyazi='nvim ~/.config/yazi/keymap.toml'
  alias cskhd='nvim ~/.config/skhd/skhdrc'
  alias csket='nvim ~/.config/sketchybar/sketchybarrc'
  alias ckitty='nvim ~/.config/kitty/kitty.conf'
  alias cwez='nvim ~/.config/wezterm/wezterm.lua'
elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
  alias op='xdg-open'
  alias l='eza -lh --icons=auto' # long list
  alias ls='eza -1 --icons=auto' # short list
  alias ll='eza -lha --icons=auto --sort=name --group-directories-first' # long list all
  alias ld='eza -lhD --icons=auto' # long list dirs
  alias lt='eza --icons=auto --tree' # list folder as tree

  alias un='$aurhelper -Rns' # uninstall package
  alias up='$aurhelper -Syu' # update system/package/aur
  alias pf='$aurhelper -Qs' # list installed package
  alias ps='$aurhelper -Ss' # search available package
  alias pi='$aurhelper -S' # install package
  alias pc='$aurhelper -Sc' # remove unused cache
  alias po='$aurhelper -Qtdq | $aurhelper -Rns -' # remove unused packages, also try > $aurhelper -Qqd | $aurhelper -Rsu --print -

  alias ekeyd='sudo systemctl start keyd'
  alias rkeyd='sudo systemctl restart keyd'
  alias skeyd='sudo systemctl stop keyd'
  alias e='sudo systemctl start shellcrash'
  alias ecrash='sudo systemctl start shellcrash'
  alias rcrash='sudo systemctl restart shellcrash'
  alias scrash='sudo systemctl stop shellcrash'

  alias getbright='ddcutil getvcp 10'
  alias setbright='ddcutil setvcp 10'

  alias openbg='alacritty --class "kitty-bg" -e "/home/fireond/.dotfiles/hyprland/.config/hypr/cavabg.sh"'
  alias hyprcli='hyprctl clients'
  alias hyprmon='hyprctl monitors'

  alias mindustry='env SDL_VIDEODRIVER=x11 java -jar ~/Desktop/Mindustry-155_1.jar'
  alias thussl='sudo openconnect --protocol=pulse https://sslvpn.tsinghua.edu.cn --useragent Pulse-Secure/9.1.11.6725 --user=2022010860 --passwd-on-stdin < ~/Documents/texts/thussl-pass.txt'

  alias ssh_server_reverse='ssh -fNR 1080:localhost:7897 deng'
  alias ssh_server_chat='ssh -fNL 8081:localhost:8081 -L 4000:localhost:4000 deng'
  alias stop='~/.local/bin/fleetop/fleetop-linux-amd64 --config /home/fireond/.local/bin/fleetop/hosts.json'
  alias chat_info='curl --noproxy "*" -s http://localhost:4000/key/info -H "Authorization: Bearer sk-bWGHv6wXl2p6ZtI8j-d8kw"'
fi

alias c='clear'
alias b='btop'
alias v='~/.local/share/bin/auto_padding_nvim.sh'
alias nvim='~/.local/share/bin/auto_padding_nvim.sh'
alias vobs='~/.local/share/bin/auto_padding_nvim_obsidian.sh'
alias nv='nohup neovide &> /dev/null &'
alias t='tmux'
alias vi='nvim'
alias vf='nvim $(fzf)'
alias m='musicfox'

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
alias lg='lazygit'
alias sd='ssh deng'

alias szsh='source ~/.zshrc'
alias czsh='nvim ~/.zshrc'
alias cbash='nvim ~/.bashrc'
alias sbash='source ~/.bashrc'

alias ica='ipython --profile=calculate'
alias pdf="fd --type f --extension pdf . ~ | fzf | xargs -r -I {} sh -c 'nohup zathura \"{}\" &> /dev/null &'"
alias spdf="fd --type f --extension pdf . ~ | fzf | xargs -r -I {} sh -c 'nohup sioyek \"{}\" &> /dev/null &'"

# pyenv
alias cal='source ~/pyenv/calculator/bin/activate'
# alias qq='source ~/pyenv/qldpc/bin/activate'
alias base='source ~/pyenv/base/bin/activate'
alias zsz='conda activate zsz'

eval "$(zoxide init zsh)"
# Check that the function `starship_zle-keymap-select()` is defined.
# xref: https://github.com/starship/starship/issues/3418
type starship_zle-keymap-select >/dev/null || \
  {
    eval "$(starship init zsh)"
  }
if [[ "$OSTYPE" == "darwin"* ]]; then
  source "$HOME/.dotfiles/macos/zsh.conf"
elif [[ -x /home/linuxbrew/.linuxbrew/bin/brew ]]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv bash)"
fi
