export ZSH="$HOME/.zsh"
source "$ZSH/common.zsh"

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
fi

alias b='btop'
alias v='~/.local/share/bin/auto_padding_nvim.sh'
alias nvim='~/.local/share/bin/auto_padding_nvim.sh'
alias vobs='~/.local/share/bin/auto_padding_nvim_obsidian.sh'
alias nv='nohup neovide &> /dev/null &'
alias m='musicfox'

alias lg='lazygit'
alias sd='ssh deng'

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


# Added by Antigravity CLI installer
export PATH="/home/fireond/.local/bin:$PATH"
