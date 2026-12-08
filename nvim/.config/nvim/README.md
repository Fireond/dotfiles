# Personal Neovim config

Neovim config for writing latex and markdown. Using [LazyVim](https://github.com/LazyVim/LazyVim) as starter.

## Linux server deployment

The desktop profile loads by default. Use `DOTFILES_PROFILE=server nvim` to try the
server profile locally. It has its own plugin lockfile and includes Python LSP,
virtual environment selection, debugging, testing, Git and the shared keymaps.

From the dotfiles checkout, commit the configuration and deployment scripts. Run:

```sh
./dot bootstrap lab --profile server
./dot sync lab
```

Replace `lab` with your SSH host or alias. Either command accepts a Git revision
after the host and optional profile flag. The default is the local `HEAD` commit.
The scripts transfer the committed Neovim configuration over SSH.

On Linux x86_64 and ARM64, the scripts install Neovim, Yazi, tmux, Zsh and
their tools in your user data directory. The server needs standard Linux
utilities, including `tar`, `flock`, `timeout`, and `sha256sum`, plus curl or wget
and access to GitHub and conda-forge. The bootstrap also installs missing
Pyright and Ruff through Mason.

Commands are linked into `~/.local/bin`. If a command already exists there,
deployment keeps it and prints the path to the managed command. Use a shell
with `~/.local/bin` on its `PATH`. Server configuration deployment covers
Neovim, and Yazi, tmux, and Zsh are available as programs.

Bootstrap backs up existing configuration. Each update verifies the locked
plugin versions and Python LSP against a staged release before switching the
`nvim` symlink. Releases remain in `${XDG_DATA_HOME:-~/.local/share}/dotfiles-nvim/releases`.
