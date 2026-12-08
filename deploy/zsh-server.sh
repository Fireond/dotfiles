#!/usr/bin/env bash
set -euo pipefail
umask 077

progress() {
  printf '[%s] dot/zsh: %s\n' "$(date +%H:%M:%S)" "$*" >&2
}

fail() {
  progress "Error: $*"
  exit 1
}

pins=$1
data_home=${XDG_DATA_HOME:-"$HOME/.local/share"}
store="$data_home/dotfiles-zsh"
nvim_store="$data_home/dotfiles-nvim"
zsh="$HOME/.local/bin/zsh"
target="$HOME/.zshrc"
[[ -x $zsh ]] || fail 'Run bootstrap to install Zsh first.'
[[ ! -e $target || -f $target ]] || fail "$target is not a shell configuration file."
mkdir -p -- "$store/releases" "$store/plugins"
progress "Acquiring deployment lock (up to 30s)."
exec 9>"$store/deploy.lock"
flock -w 30 9 || fail 'Another Zsh deployment is running.'

stage=$(mktemp -d "$store/.new.XXXXXXXX")
rc=
cleanup() {
  rm -rf -- "$stage"
  if [[ -n $rc ]]; then
    rm -f -- "$rc"
  fi
}
trap cleanup EXIT

progress "Receiving and unpacking the Zsh profile."
tar --extract --file=- --no-same-owner --no-same-permissions --directory="$stage" 9>&-
profile="$stage/zsh/.zsh"
mv -- "$stage/starship/.config/starship.toml" "$profile/starship.toml"
[[ -f $profile/common.zsh && -f $profile/server.zsh ]] || fail 'Missing Zsh profile.'

local_bin="$HOME/.local/bin"
export PATH="$local_bin:$PATH"
tools="$store/tools-1"
if [[ ! -f $tools/.ready ]]; then
  progress "Installing Starship, zoxide, and eza."
  manager="$nvim_store/micromamba-2.10.0-0"
  [[ -x $manager ]] || fail 'The Neovim bootstrap must provision Micromamba first.'
  XDG_CACHE_HOME="$nvim_store/mamba/cache" CONDA_PKGS_DIRS="$nvim_store/mamba/pkgs" \
    "$manager" --no-rc --root-prefix "$nvim_store/mamba" create --yes --prefix "$tools" \
    --override-channels --channel https://conda.anaconda.org/conda-forge starship zoxide eza 9>&-
  for command in starship zoxide eza; do
    "$tools/bin/$command" --version
  done
  touch -- "$tools/.ready"
fi
ln -s -- "$tools" "$profile/tools"

# Prefer the Git binary installed with the editor.
git_bin="$local_bin/nvim"
git_bin=$(readlink -f -- "$git_bin")
git_bin="${git_bin%/*}/bin/git"
if [[ ! -x $git_bin ]]; then
  git_bin=$(command -v git) || fail 'Git is required to install the pinned Zsh plugins.'
fi
progress "Preparing the pinned Zsh plugins."
mkdir -- "$profile/plugins"
while read -r name commit url; do
  [[ $name =~ ^[a-z0-9-]+$ && $commit =~ ^[0-9a-f]{40}$ && $url == https://github.com/* ]] ||
    fail 'Invalid Zsh plugin pin.'
  plugin="$store/plugins/$name-$commit"
  if [[ ! -d $plugin ]]; then
    progress "Downloading Zsh plugin $name."
    checkout="$stage/$name"
    "$git_bin" init --quiet "$checkout"
    "$git_bin" -C "$checkout" fetch --quiet --depth=1 "$url" "$commit" 9>&-
    "$git_bin" -C "$checkout" checkout --quiet --detach FETCH_HEAD
    mv -T -- "$checkout" "$plugin"
  fi
  ln -s -- "$plugin" "$profile/plugins/$name"
done <<< "$pins"

key=$(cd "$profile" && { sha256sum common.zsh server.zsh starship.toml; printf '%s\n' "$pins" "$tools"; } | sha256sum)
release="$store/releases/${key%% *}"
if [[ ! -d $release ]]; then
  mv -T -- "$profile" "$release"
fi
progress "Checking that the Zsh profile loads."
TERM=xterm-256color "$zsh" -dfi -c '
  source "$1" || exit 1
  alias v gs ll >/dev/null || exit 1
  (( $+functions[zvm_init] && $+functions[z] )) || exit 1
  command -v starship >/dev/null || exit 1
' zsh "$release/server.zsh" 9>&- || fail 'Zsh profile verification failed.'

start='# >>> dotfiles server zsh >>>'
rc=$(mktemp "$HOME/.zshrc.dotfiles.XXXXXXXX")
if [[ -f $target ]]; then
  cat -- "$target" > "$rc"
  chmod --reference="$target" "$rc"
fi
if ! grep -Fxq "$start" "$rc"; then
  cat >> "$rc" <<'ZSHRC'

# >>> dotfiles server zsh >>>
source "${XDG_DATA_HOME:-$HOME/.local/share}/dotfiles-zsh/current/server.zsh"
# <<< dotfiles server zsh <<<
ZSHRC
  "$zsh" -n "$rc"
  if [[ -f $target ]]; then
    backup=$(mktemp "$HOME/.zshrc.backup.XXXXXXXX")
    cp -pL -- "$target" "$backup"
    printf 'Previous Zsh configuration backed up at %s\n' "$backup"
  fi
fi

progress "Activating the verified Zsh profile."
ln -s -- "$release" "$stage/current"
mv -Tf -- "$stage/current" "$store/current"
if ! cmp -s -- "$target" "$rc"; then
  mv -Tf -- "$rc" "$target"
fi
printf 'Zsh server configuration deployed at %s\n' "$target"
