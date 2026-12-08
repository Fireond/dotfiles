# Sourced by nvim-server.sh while the deployment lock is held.

install_server_tools() {
  local manifest=$1
  local platform expected compiler manager download checksum directory status
  local -a packages fetch

  case "$(uname -m)" in
    x86_64)
      platform=linux-64
      expected=701f39c06f8e6a670a0e186c8479b9e5c0502a2f0cda6cef65d83bdd2875e8bd
      compiler=x86_64-conda-linux-gnu-cc
      ;;
    aarch64|arm64)
      platform=linux-aarch64
      expected=3bb56786e21b9b24024f599fe9185b4a59dc3f9f59937a42311ee583adbbb23c
      compiler=aarch64-conda-linux-gnu-cc
      ;;
    *) fail "No server toolchain for architecture $(uname -m)." ;;
  esac
  local version=2.10.0-0
  manager="$store/micromamba-$version"
  checksum=$(
    { printf '%s\n' "$version"; cat -- "$manifest" "$stage/deploy/server-command.sh"; } | sha256sum
  )
  directory="$store/toolchains/$platform-${checksum:0:20}"
  toolchain="$directory"

  if [[ -f $directory/.ready ]]; then
    progress "Reusing the installed toolchain."
    return
  fi

  if [[ ! -x $manager ]]; then
    local url="https://github.com/mamba-org/micromamba-releases/releases/download/$version/micromamba-$platform"
    record_lock_owner "downloading Micromamba"
    progress "Downloading Micromamba $version for $platform (up to 4m)."
    download="$stage/micromamba"
    if command -v curl >/dev/null; then
      fetch=(curl --fail --location --silent --show-error --retry 3 --connect-timeout 15 --max-time 180
        --output "$download" "$url")
    elif command -v wget >/dev/null; then
      fetch=(wget --https-only --timeout=30 --tries=3 --output-document="$download" "$url")
    else
      fail 'The server needs curl or wget to download Micromamba.'
    fi
    # The worker owns the deployment lock. A downloader must not inherit it.
    timeout --kill-after=5s 240s "${fetch[@]}" 9>&- || {
      status=$?
      progress "Micromamba download stopped (exit $status)."
      return "$status"
    }
    progress "Checking the Micromamba download checksum."
    printf '%s  %s\n' "$expected" "$download" | sha256sum --check --status ||
      fail 'The Micromamba download failed the SHA-256 check.'
    chmod u+x -- "$download"
    mv -T -- "$download" "$manager"
  fi

  record_lock_owner "installing user-space tools"
  progress "Installing user-space tools with Micromamba. The first install can take a few minutes."
  mapfile -t packages < "$manifest"
  mkdir -p -- "$store/toolchains"
  # A Conda environment contains absolute paths and must be installed in its final directory.
  if [[ -d $directory ]]; then
    rm -rf -- "$directory"
  fi
  XDG_CACHE_HOME="$store/mamba/cache" CONDA_PKGS_DIRS="$store/mamba/pkgs" \
    "$manager" --no-rc --root-prefix "$store/mamba" create --yes --prefix "$directory" \
    --platform "$platform" --override-channels --channel https://conda.anaconda.org/conda-forge "${packages[@]}" 9>&-
  mkdir -- "$directory/deps" "$directory/commands" "$directory/compiler"

  local tool
  for tool in git curl rg fd fzf node npm unzip tree-sitter make; do
    [[ -x $directory/bin/$tool ]] || fail "The toolchain is missing $tool."
    ln -s -- "$directory/bin/$tool" "$directory/deps/$tool"
  done
  [[ -x $directory/bin/$compiler ]] || fail 'The toolchain is missing its C compiler.'
  ln -s -- "$directory/bin/$compiler" "$directory/compiler/cc"
  install -m 700 -- "$stage/deploy/server-command.sh" "$directory/launch"
  for tool in nvim yazi ya tmux zsh rg fd fzf; do
    [[ -x $directory/bin/$tool ]] || fail "The toolchain is missing $tool."
    ln -s -- ../launch "$directory/commands/$tool"
  done

  progress "Checking the installed programs."
  "$directory/commands/nvim" --headless -u NONE -i NONE \
    '+lua if vim.fn.has("nvim-0.12") ~= 1 or not jit then vim.cmd.cquit() end' +qa
  TERM=xterm-256color "$directory/commands/yazi" --version
  "$directory/commands/ya" --version
  "$directory/commands/tmux" -V
  "$directory/commands/zsh" --version
  touch -- "$directory/.ready"
}

link_server_tools() {
  local public_bin="$HOME/.local/bin"
  local commands="$target/../tools/commands"
  local tool link
  mkdir -p -- "$public_bin"
  for tool in nvim yazi ya tmux zsh rg fd fzf; do
    link="$public_bin/$tool"
    if [[ $(readlink -- "$link" || true) == "$commands/$tool" ]]; then
      continue
    fi
    if ! ln -sT -- "$commands/$tool" "$link" 2>/dev/null; then
      if [[ ! -e $link && ! -L $link ]]; then
        fail "Could not create the command link $link."
      fi
      printf 'Existing command kept at %s. Managed command available at %s.\n' "$link" "$commands/$tool" >&2
    fi
  done
  printf 'Commands available in %s (add it to PATH if needed).\n' "$public_bin"
}
