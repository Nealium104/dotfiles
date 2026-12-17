#!/usr/bin/env bash

set -e

repo="$(dirname "$(readlink -f "$0")")"

# --versions prints what's installed and exits without changing anything.
# --upgrade also upgrades every tool that isn't pinned.
# --cleanup runs cleanup.yml (removes replaced tools) instead of setup.yml.
# anything else is passed straight to ansible-playbook (e.g. --check)
upgrade=false
playbook=setup.yml
args=()
for arg in "$@"; do
  case "$arg" in
    --versions) exec "$repo/scripts/versions.sh" ;;
    --upgrade)
      upgrade=true
      args+=(-e upgrade=true)
      ;;
    --cleanup | --clean) playbook=cleanup.yml ;;
    -h | --help)
      echo "usage: install.sh [--versions | --cleanup] [--upgrade] [ansible-playbook options, e.g. --check]"
      exit 0
      ;;
    *) args+=("$arg") ;;
  esac
done

# ask for the sudo password once and hand it to ansible. sudo's own cache
# can't cover ansible: sudo remembers a password per terminal, and ansible runs
# its tasks in a session of their own, detached from this one. skipped when
# sudo doesn't want a password (-k first, so a cached one doesn't count)
sudo -k
if ! sudo -n true 2>/dev/null; then
  read -rsp "[sudo] password for $USER: " become_pass
  echo
  if ! sudo -S -p '' -v <<<"$become_pass"; then
    echo "install.sh: sudo didn't accept that password" >&2
    exit 1
  fi
fi

# value of a top-level `key: value` line in group_vars
pin() { awk -F': *' -v k="$1" '$1 == k { print $2 }' "$repo/ansible/group_vars/all.yml"; }

# the bootstrap, in order: mise, then uv from mise, then ansible run from uv.
# ansible installs everything else. each step is skipped when it's already
# there; the playbook keeps the rest at their wanted versions after that

# the playbook refreshes the package lists itself, so this is only for a
# machine that doesn't have these yet. the compiler is for tools with no
# release binary
apt=() pacman=()
command -v git >/dev/null || { apt+=(git); pacman+=(git); }
command -v curl >/dev/null || { apt+=(curl); pacman+=(curl); }
command -v cc >/dev/null || { apt+=(build-essential); pacman+=(base-devel); }
command -v cmake >/dev/null || { apt+=(cmake); pacman+=(cmake); }
[ -x /usr/bin/python3 ] || { apt+=(python3); pacman+=(python); }
if [ "${#apt[@]}" -gt 0 ]; then
  if command -v pacman >/dev/null; then
    # no -y: syncing the lists without upgrading is a partial upgrade on arch
    sudo pacman -S --needed --noconfirm "${pacman[@]}"
  else
    sudo apt update
    sudo apt install -y "${apt[@]}"
  fi
fi

# ~/.local/bin isn't on PATH yet in this shell on a fresh machine
export PATH="$HOME/.local/bin:$PATH"

# mise installs and pins the dev tools (mise/.config/mise/config.toml). its
# installer checks the download against the release's checksums
mise_version=$(pin mise_version)
if [ "$(mise --version 2>/dev/null | cut -d' ' -f1)" != "${mise_version#v}" ]; then
  curl -fsSL https://mise.run | MISE_VERSION=$mise_version MISE_INSTALL_PATH="$HOME/.local/bin/mise" sh
fi

# the uv pinned in mise's config, which isn't linked into place until the
# playbook runs
uv_version=$(sed -nE 's/^uv *= *"([^"]+)".*/\1/p' "$repo/mise/.config/mise/config.toml")
uv() { mise exec "uv@$uv_version" -- uv "$@"; }

# ansible-playbook belongs to ansible-core; the ansible package beside it adds
# the community collections. --force takes over commands an earlier pipx
# install linked into ~/.local/bin. the distro's python, because left to itself
# uv prefers any python it has downloaded for a project, however old.
# keyed on the site-packages dir for the distro's current python, so a
# release upgrade that moves python3 on (e.g. 3.10 -> 3.12) rebuilds the venv
# instead of leaving one whose packages its python can no longer see
py_version=$(/usr/bin/python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])')
if [ ! -d "$HOME/.local/share/uv/tools/ansible-core/lib/python$py_version" ]; then
  uv tool install --force --reinstall --python /usr/bin/python3 --with ansible ansible-core
fi

if $upgrade; then
  uv tool upgrade ansible-core
fi

# run from ansible/ so ansible.cfg is picked up
cd "$repo/ansible" || exit 1

# this playbook has no vaulted content; .bashrc points ansible at a vault
# password script that may not exist on this machine, which is a hard error
unset ANSIBLE_VAULT_PASSWORD_FILE

# ansible only takes the password from a real file. it's readable by this user
# alone, kept in memory rather than on disk where the system has a runtime
# directory, and removed when this script exits
if [ -n "${become_pass+set}" ]; then
  pass_file=$(umask 077 && mktemp -p "${XDG_RUNTIME_DIR:-/tmp}" install-become.XXXXXX)
  trap 'rm -f "$pass_file"' EXIT
  printf '%s\n' "$become_pass" > "$pass_file"
  args+=(--become-password-file "$pass_file")
  # for the AUR helper, which runs sudo itself (scripts/askpass.sh)
  export INSTALL_BECOME_PASS_FILE="$pass_file"
fi

ansible-playbook "${args[@]}" "$playbook"
