# dotfiles

My development environment for Arch and Ubuntu (native or under WSL): the
tools, and the configs for them.

## Setup

```sh
git clone https://github.com/Nealium104/dotfiles ~/dotfiles
cd ~/dotfiles
./install.sh
```

It asks for the sudo password once and is safe to rerun: anything already
installed at the wanted version is skipped.

## Commands

After the first run, `make` covers everything:

- `make install`: install anything missing or at the wrong version
- `make upgrade`: also bring everything unpinned to its latest release
- `make check`: show what install would change, without changing it
- `make versions`: installed version of every tool next to the wanted one
- `make outdated`: pinned tools that have a newer release
- `make cleanup`: remove old copies of tools that have been replaced
- `make cleanup-check`: show what cleanup would remove
- `make lint`: shellcheck and ansible-lint

Each is a thin wrapper around `./install.sh`, which passes any other option
straight to `ansible-playbook`.

## How it works

`install.sh` bootstraps [mise](https://mise.jdx.dev), then `uv` from mise,
then Ansible, and runs the playbook in `ansible/setup.yml`. The playbook
installs the system packages and the tools, and links the configs into place.

- **Dev tools** (neovim, node, go, rust, ripgrep, fd, ...) come from mise, at
  the versions pinned in `mise/.config/mise/config.toml`, on every distro.
  Edit that file (or run `mise use -g tool@version`, which edits it) and run
  `make install`. Tools for only some machines are in `ansible/files/mise/`,
  linked into `~/.config/mise/conf.d/`. Interactive shells run
  `mise activate`; everything else gets mise's shims on PATH.
- **System packages** (docker, fish, stow, compilers, ...) come from the
  distro: `apt_packages` or `pacman_packages` in `ansible/group_vars/all.yml`,
  alongside the other lists and pins. On Arch, `make upgrade` is a full
  `pacman -Syu`, and the optional packages (some from the AUR) need paru.
- **Configs** are the top-level directories (`bash/`, `nvim/`, `git/`, ...).
  Each is a [stow](https://www.gnu.org/software/stow/) package laid out as it
  should appear under `~`. To add one, create the directory, add it to
  `stow_packages`, and add its path to the conflict check in `setup.yml`.
  The Hyprland desktop's packages (`hypr/`, `waybar/`, ...) are in
  `stow_packages_desktop`, stowed on Arch only; its monitor layout and NVIDIA
  variables are this machine's. `autohotkey/` is the exception: Windows-only scripts, copied rather than
  stowed.
- **Replaced tools** go in `ansible/cleanup.yml`, which removes an old copy
  only once its replacement exists.

## On WSL

Fonts, WezTerm, AutoHotkey and Zellij are installed on the Windows side with
Scoop (user-space, no UAC prompts; only the Zellij config symlink needs UAC
once). The scripts in `autohotkey/` are copied
to `Documents\AutoHotkey` and started at login. `/etc/wsl.conf` and the
Windows `.wslconfig` are written too; changes to those need `wsl --shutdown`, and on a fresh distro the first
run stops after writing them and asks for that.

If Discord is installed on Windows, `npiperelay` is downloaded so Neovim's
cord plugin can reach it and show what's being edited.
