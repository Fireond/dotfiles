#!/usr/bin/env bash
set -euo pipefail
umask 077

progress() {
  printf '[%s] dot/nvim: %s\n' "$(date +%H:%M:%S)" "$*" >&2
}

fail() {
  progress "Error: $*"
  exit 1
}

action=$1
revision=$2
[[ $action == bootstrap || $action == sync ]] || fail 'Unknown deployment action.'
[[ $revision =~ ^([0-9a-f]{40}|[0-9a-f]{64})$ ]] || fail 'Invalid commit ID.'
[[ $(uname -s) == Linux ]] || fail 'The Neovim server profile targets Linux.'

progress "Checking Linux prerequisites."
export PATH="$HOME/.local/bin:$PATH"
missing=()
for command in tar flock timeout sha256sum; do
  command -v "$command" >/dev/null || missing+=("$command")
done
(( ${#missing[@]} == 0 )) || fail "Missing basic Linux utilities: ${missing[*]}"

config_home=${XDG_CONFIG_HOME:-"$HOME/.config"}
data_home=${XDG_DATA_HOME:-"$HOME/.local/share"}
store="$data_home/dotfiles-nvim"
releases="$store/releases"
target="$config_home/nvim"
release="$releases/$revision"
mkdir -p -- "$config_home" "$releases"
lock_file="$store/deploy.lock"
progress "Acquiring deployment lock (up to 30s)."
exec 9<>"$lock_file"
if ! flock -w 30 9; then
  if IFS= read -r owner < "$lock_file" && [[ -n $owner ]]; then
    progress "Last recorded lock holder: $owner"
  fi
  fail 'Another Neovim deployment is in progress.'
fi

record_lock_owner() {
  printf 'PID %s, %s %s, %s\n' "$$" "$action" "${revision:0:12}" "$*" > "$lock_file"
}

record_lock_owner "preparing the configuration"

previous=$(readlink -- "$target" || true)
if [[ $action == sync && $previous != "$releases/"*/nvim ]]; then
  fail "No managed Neovim configuration at $target. Run bootstrap first."
fi

stage=$(mktemp -d "$releases/.new.XXXXXXXX")
link_dir=
backup=
cleanup() {
  local status=$?
  if [[ -n $backup && ! -e $target && ! -L $target ]]; then
    mv -T -- "$backup/nvim" "$target" || true
  fi
  if [[ -n $link_dir ]]; then
    rm -rf -- "$link_dir"
  fi
  rm -rf -- "$stage"
  return "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

progress "Receiving and unpacking the configuration archive."
tar --extract --file=- --no-same-owner --no-same-permissions --directory="$stage" 9>&-
mv -- "$stage/nvim/.config/nvim" "$stage/editor"
rmdir -- "$stage/nvim/.config" "$stage/nvim"
mv -- "$stage/editor" "$stage/nvim"
[[ -f $stage/nvim/init.lua && -f $stage/nvim/lazy-lock.server.json && -f $stage/deploy/nvim-check.lua ]] ||
  fail 'This commit is missing the Neovim server profile.'
printf '%s\n' server > "$stage/nvim/.dotfiles-profile"
cp -- "$stage/nvim/lazy-lock.server.json" "$stage/expected-lock.json"

[[ -f $stage/deploy/server-tools.sh && -f $stage/deploy/server-tools.txt && -f $stage/deploy/server-command.sh ]] ||
  fail 'This commit is missing the server toolchain installer.'
source "$stage/deploy/server-tools.sh"
record_lock_owner "preparing the toolchain"
install_server_tools "$stage/deploy/server-tools.txt"
ln -s -- "$toolchain" "$stage/tools"

record_lock_owner "verifying Neovim"
progress "Verifying Neovim ${revision:0:12}."
(
  cd -- "$stage"
  unset DOTFILES_PROFILE NVIM_APPNAME LAZY
  export XDG_CONFIG_HOME="$stage"
  timeout --kill-after=10s 10m "$toolchain/commands/nvim" --headless -i NONE -u "$stage/deploy/nvim-check.lua"
) 9>&- || fail 'Neovim verification failed. The active configuration was not replaced.'
cmp -s -- "$stage/expected-lock.json" "$stage/nvim/lazy-lock.server.json" ||
  fail 'Plugin installation changed the server lockfile. Update the lockfile in Git and retry.'

if [[ -d $release ]]; then
  [[ $(readlink -- "$release/tools") == "$toolchain" ]] ||
    fail "The stored release uses a different toolchain: $release"
  diff -qr -- "$stage/nvim" "$release/nvim" ||
    fail "The stored release differs from Git: $release/nvim"
else
  rm -r -- "$stage/deploy"
  rm -f -- "$stage/expected-lock.json" "$stage/pyproject.toml" "$stage/dotfiles_check.py"
  mv -T -- "$stage" "$release"
fi
record_lock_owner "activating the configuration"
progress "Linking tools and activating the verified release."
link_server_tools
if [[ $previous == "$release/nvim" ]]; then
  printf 'Neovim is already at %s\n' "$revision"
  exit
fi

link_dir=$(mktemp -d "$config_home/.nvim-link.XXXXXXXX")
ln -s -- "$release/nvim" "$link_dir/nvim"
if [[ ( -e $target || -L $target ) && $previous != "$releases/"*/nvim ]]; then
  backup=$(mktemp -d "$config_home/nvim.backup.XXXXXXXX")
  mv -T -- "$target" "$backup/nvim"
  printf 'Previous configuration backed up at %s\n' "$backup/nvim"
fi
mv -Tf -- "$link_dir/nvim" "$target"
printf 'Neovim server profile deployed at %s (%s)\n' "$target" "$revision"
