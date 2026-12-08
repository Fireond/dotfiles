#!/usr/bin/env bash
set -euo pipefail
umask 077

progress() {
  printf '[%s] dot/tmux: %s\n' "$(date +%H:%M:%S)" "$*" >&2
}

fail() {
  progress "Error: $*"
  exit 1
}

pins=$1
data_home=${XDG_DATA_HOME:-"$HOME/.local/share"}
store="$data_home/dotfiles-tmux"
local_bin="$HOME/.local/bin"
tmux="$local_bin/tmux"
target="$HOME/.tmux.conf"
[[ -x $tmux ]] || fail 'Run bootstrap to install tmux first.'
[[ ! -e $target || -f $target ]] || fail "$target is not a tmux configuration file."
mkdir -p -- "$store/releases" "$store/plugins"
exec 9<>"$store/deploy.lock"
progress "Acquiring deployment lock (up to 30s)."
flock -w 30 9 || fail 'Another tmux deployment is running.'

stage=$(mktemp -d "$store/.new.XXXXXXXX")
rc=
check_dir=
cleanup() {
  if [[ -n $check_dir ]]; then
    "$tmux" -S "$check_dir/socket" kill-server >/dev/null 2>&1 || true
    rm -rf -- "$check_dir"
  fi
  if [[ -n $rc ]]; then
    rm -f -- "$rc"
  fi
  rm -rf -- "$stage"
}
trap cleanup EXIT

progress "Receiving the shared shortcuts and server settings."
tar --extract --file=- --no-same-owner --no-same-permissions --directory="$stage" 9>&-
profile="$stage/tmux/.tmux"
[[ -f $profile/common.conf && -f $profile/server.conf ]] || fail 'Missing tmux profile.'

export PATH="$local_bin:$PATH"
launcher=$(readlink -f -- "$tmux")
git_bin="${launcher%/*}/bin/git"
if [[ ! -x $git_bin ]]; then
  git_bin=$(command -v git) || fail 'Git is required to install the pinned tmux plugins.'
fi
mkdir -- "$profile/plugins"
while read -r name commit url; do
  [[ $name =~ ^[a-z0-9-]+$ && $commit =~ ^[0-9a-f]{40}$ && $url == https://github.com/* ]] ||
    fail 'Invalid tmux plugin pin.'
  plugin="$store/plugins/$name-$commit"
  if [[ ! -d $plugin ]]; then
    progress "Downloading tmux plugin $name."
    checkout="$stage/$name"
    "$git_bin" init --quiet "$checkout"
    "$git_bin" -C "$checkout" fetch --quiet --depth=1 "$url" "$commit" 9>&-
    "$git_bin" -C "$checkout" checkout --quiet --detach FETCH_HEAD
    mv -T -- "$checkout" "$plugin"
  fi
  ln -s -- "$plugin" "$profile/plugins/$name"
done <<< "$pins"

key=$(cd "$profile" && { sha256sum common.conf server.conf; printf '%s\n' "$pins"; } | sha256sum)
release="$store/releases/${key%% *}"
if [[ ! -d $release ]]; then
  mv -T -- "$profile" "$release"
fi

progress "Checking theme, mouse and pane keys on an isolated tmux socket."
check_dir=$(mktemp -d /tmp/dot-tmux.XXXXXXXX)
(
  unset TMUX TMUX_PANE
  export TMUX_TMPDIR="$check_dir"
  check=("$tmux" -S "$check_dir/socket")
  "${check[@]}" -f /dev/null new-session -d -s dot-check 'sleep 45'
  timeout 25s "${check[@]}" source-file "$release/server.conf"
  [[ $("${check[@]}" show-options -gqv @catppuccin_flavor) == macchiato ]]
  [[ $("${check[@]}" show-options -gqv mouse) == on ]]
  [[ $("${check[@]}" show-options -sqv set-clipboard) == on ]]
  [[ $("${check[@]}" show-options -gwqv mode-keys) == vi ]]
  "${check[@]}" list-keys -T root C-h | grep -Fq 'select-pane -L'
  "${check[@]}" list-keys -T root 'C-\' | grep -Fq 'select-pane -l'
  [[ -n $("${check[@]}" show-options -gqv @thm_bg) ]]
) 9>&- || fail 'The tmux profile did not pass verification.'

marker='# >>> dotfiles server tmux >>>'
rc=$(mktemp "$HOME/.tmux.conf.dotfiles.XXXXXXXX")
if [[ -f $target ]]; then
  cat -- "$target" > "$rc"
  chmod --reference="$target" "$rc"
fi
if ! grep -Fxq "$marker" "$rc"; then
  cat >> "$rc" <<'TMUXRC'

# >>> dotfiles server tmux >>>
source-file -F "#{?XDG_DATA_HOME,#{XDG_DATA_HOME},#{HOME}/.local/share}/dotfiles-tmux/current/server.conf"
# <<< dotfiles server tmux <<<
TMUXRC
  if [[ -f $target ]]; then
    backup=$(mktemp "$HOME/.tmux.conf.backup.XXXXXXXX")
    cp -pL -- "$target" "$backup"
    progress "Previous tmux configuration backed up at $backup."
  fi
fi

ln -s -- "$release" "$stage/current"
mv -Tf -- "$stage/current" "$store/current"
if ! cmp -s -- "$target" "$rc"; then
  mv -Tf -- "$rc" "$target"
fi
progress "tmux server configuration deployed at $target."
