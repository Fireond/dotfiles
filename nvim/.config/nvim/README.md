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
The scripts transfer the committed Neovim configuration over SSH. Progress
messages on stderr identify the component and the current step. When using
`--local-download`, the tunnel also reports its status every 15 seconds.

If the server cannot download packages directly, add `--local-download`:

```sh
./dot bootstrap lab --profile server --local-download
./dot sync lab --local-download
```

This uses Python 3.8 or newer on the local machine and a temporary SSH reverse
forward. The local machine connects to the package sources, passing HTTPS
through to the server for its normal certificate checks.

On Linux x86_64 and ARM64, the scripts install Neovim, Yazi, tmux, Zsh and
their tools in your user data directory. The server needs standard Linux
utilities, including `tar`, `flock`, `timeout`, and `sha256sum`, plus curl or wget
and a route to GitHub and conda-forge through either direct access or
`--local-download`. The bootstrap installs missing Pyright and Ruff through Mason.

Commands are linked into `~/.local/bin`. If a command already exists there,
deployment keeps it and prints the path to the managed command. Use a shell with `~/.local/bin` on its `PATH`.

Bootstrap and sync also install the shared Zsh profile after the Neovim
deployment. Use `./dot shell lab --local-download` for a Zsh-only update when
your server needs downloads relayed. The managed profile is sourced at the
end of the existing `~/.zshrc`, so host-specific setup such as Conda remains
available. Start `zsh` from your login shell to use the profile.

Bootstrap and sync also deploy the Yazi server profile. Use
`./dot yazi lab --local-download` for a Yazi-only update. The server profile
uses the managed Neovim to open editable files and includes the navigation
plugins from the dotfiles checkout.

Bootstrap and sync also deploy the shared tmux keys and the pinned
Catppuccin and tmux-sensible plugins. Use `./dot tmux lab --local-download`
for a tmux-only update. The worker validates the profile using an isolated
tmux socket before adding its source line to the existing `~/.tmux.conf`.
New tmux servers load the profile at startup.

Bootstrap backs up existing configuration. Each update verifies the locked
plugin versions and Python LSP against a staged release before switching the
`nvim` symlink. Releases remain in `${XDG_DATA_HOME:-~/.local/share}/dotfiles-nvim/releases`.
