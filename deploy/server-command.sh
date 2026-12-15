#!/usr/bin/env bash
set -euo pipefail

program=${0##*/}
launcher=$(readlink -f -- "$0")
prefix=${launcher%/*}
case "$program" in
  nvim|yazi|ya)
    if [[ $program == nvim && -z ${CC:-} ]] && ! command -v cc >/dev/null; then
      export CC="$prefix/compiler/cc"
      export PATH="$PATH:$prefix/compiler"
    fi
    # Prefer the editor's tools while leaving the user's project Python first.
    export PATH="$prefix/deps:$PATH:$prefix/bin"
    ;;
esac
if [[ $program == yazi ]]; then
  export DOTFILES_YAZI_PYTHON="$prefix/bin/python3"
fi
exec "$prefix/bin/$program" "$@"
