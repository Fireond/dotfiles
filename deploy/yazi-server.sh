#!/usr/bin/env bash
set -euo pipefail
umask 077

progress() {
  printf '[%s] dot/yazi: %s\n' "$(date +%H:%M:%S)" "$*" >&2
}

fail() {
  progress "Error: $*"
  exit 1
}

yazi="$HOME/.local/bin/yazi"
[[ -x $yazi ]] || fail 'Run bootstrap to install Yazi first.'
launcher=$(readlink -f -- "$yazi")
python="${launcher%/*}/bin/python3"
[[ -x $python ]] || fail 'The managed Yazi toolchain is missing Python.'
data_home=${XDG_DATA_HOME:-"$HOME/.local/share"}
config_home=${XDG_CONFIG_HOME:-"$HOME/.config"}
store="$data_home/dotfiles-yazi"
target="${YAZI_CONFIG_HOME:-$config_home/yazi}"
mkdir -p -- "$store/releases" "$(dirname -- "$target")"
exec 9<>"$store/deploy.lock"
flock -w 30 9 || fail 'Another Yazi deployment is in progress.'

stage=$(mktemp -d "$store/.new.XXXXXXXX")
link_dir=
backup=
cleanup() {
  local status=$?
  if [[ -n $backup && ! -e $target && ! -L $target ]]; then
    mv -T -- "$backup" "$target" || true
  fi
  if [[ -n $link_dir ]]; then
    rm -rf -- "$link_dir"
  fi
  rm -rf -- "$stage"
  return "$status"
}
trap cleanup EXIT

progress "Receiving the server profile and bundled plugins."
tar --extract --file=- --no-same-owner --no-same-permissions --directory="$stage" 9>&-
source_dir="$stage/yazi/.config/yazi"
profile="$stage/profile"
mv -- "$source_dir/server" "$profile"
mv -- "$source_dir/init.lua" "$source_dir/plugins" "$profile/"

progress "Checking the TOML files and bundled plugin entry points."
"$python" - "$profile" <<'PYTHON'
from pathlib import Path
import sys
import tomllib

profile = Path(sys.argv[1])
with (profile / "yazi.toml").open("rb") as config:
    previewers = tomllib.load(config).get("plugin", {}).get("prepend_previewers", [])
with (profile / "keymap.toml").open("rb") as keymap:
    keys = tomllib.load(keymap)["mgr"]["prepend_keymap"]
used = {"full-border"}
used.update(previewer["run"].split()[0] for previewer in previewers)
for key in keys:
    command = key["run"].split()
    if command[0] == "plugin" and command[1] != "fzf":
        used.add(command[1])
for plugin in used:
    if not (profile / "plugins" / f"{plugin}.yazi" / "main.lua").is_file():
        raise SystemExit(f"Missing bundled Yazi plugin: {plugin}")
PYTHON
YAZI_CONFIG_HOME="$profile" "$yazi" --version >/dev/null
key=$(cd -- "$profile" && find . -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum)
release="$store/releases/${key%% *}"
if [[ ! -d $release ]]; then
  mv -T -- "$profile" "$release"
fi
previous=$(readlink -- "$target" || true)
if [[ $previous == "$release" ]]; then
  progress "The Yazi profile is already up to date."
  exit
fi

link_dir=$(mktemp -d "$(dirname -- "$target")/.yazi-link.XXXXXXXX")
ln -s -- "$release" "$link_dir/yazi"
if [[ ( -e $target || -L $target ) && $previous != "$store/releases/"* ]]; then
  backup=$(mktemp -d "$target.backup.XXXXXXXX")
  rmdir -- "$backup"
  mv -T -- "$target" "$backup"
  progress "Previous Yazi configuration backed up at $backup."
fi
mv -Tf -- "$link_dir/yazi" "$target"
progress "Yazi server configuration deployed at $target."
