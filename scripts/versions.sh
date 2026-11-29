#!/usr/bin/env bash

# Print the installed version of everything the playbook manages next to the
# version it's pinned to (or "latest" when it isn't pinned). Changes nothing.

repo="$(dirname "$(dirname "$(readlink -f "$0")")")"
vars="$repo/ansible/group_vars/all.yml"

# first, so the playbook's copies win over any other go or node on the
# machine
PATH="$HOME/.cargo/bin:$HOME/.local/bin:/usr/local/go/bin:$HOME/.local/share/fnm/aliases/default/bin:$PATH"

# value of a top-level `key: value` line in group_vars, without a leading v
pin() { awk -F': *' -v k="$1" '$1 == k { sub(/^v/, "", $2); print $2 }' "$vars"; }

# first thing that looks like a version number in a command's output
ver() { "$@" 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n1; }

apt_ver() { dpkg-query -W -f '${Version}' "$1" 2>/dev/null; }

row() {
  local tool=$1 installed=$2 wanted=$3 note=
  if [ -z "$installed" ]; then
    installed=- note=missing
  elif [ "$wanted" != latest ] && [[ "$installed" != ${wanted%x}* ]]; then
    note=differs
  fi
  printf '%-26s %-32s %-10s %s\n' "$tool" "$installed" "$wanted" "$note"
}

printf '%-26s %-32s %-10s\n' TOOL INSTALLED WANTED

row neovim "$(ver nvim --version)" "$(pin neovim_version)"
row go "$(ver go version)" "$(pin go_version)"
row fnm "$(ver fnm --version)" "$(pin fnm_version)"
row cargo-binstall "$(ver cargo binstall -V)" "$(pin binstall_version)"
row fzf "$(ver fzf --version)" "$(pin fzf_version)"
row yq "$(ver yq --version)" "$(pin yq_version)"
row hadolint "$(ver hadolint --version)" "$(pin hadolint_version)"
row tealdeer "$(ver tldr --version)" "$(pin tealdeer_version)"
row rclone "$(ver rclone version)" "$(pin rclone_version)"
row gitmux "$(ver gitmux -V)" "$(pin gitmux_version)"
row node "$(ver node --version)" "$(pin node_version).x"

while read -r name bin version; do
  row "$name" "$(ver "$bin" --version)" "$version"
done < <(sed -nE 's/^ *- *\{ *name: *([^, ]+), *bin: *([^, ]+), *version: *([^ }]+) *\}.*/\1 \2 \3/p' "$vars")

row rustc "$(ver rustc --version)" latest
row rust-analyzer "$(ver rust-analyzer --version)" latest
row ansible-lint "$(ver ansible-lint --version)" latest
row ansible-core "$(ver ansible --version)" latest
row ty "$(ver ty --version)" latest
row composer "$(ver composer --version)" latest
row webi "$(ver webi --version)" latest
row claude "$(ver claude --version)" latest
row tpm "$(git -C "$HOME/.tmux/plugins/tpm" log -1 --format='%h %cs' 2>/dev/null)" latest

apt_packages=$(awk '/^core_packages:/ { on = 1; next } on && /^ *- / { print $2; next } on && /^ *#/ { next } on { exit }' "$vars")
apt_packages+=" docker-ce"
for package in $apt_packages; do
  row "$package" "$(apt_ver "$package")" latest
done

# nerd fonts live on the windows side under WSL
choco=/mnt/c/ProgramData/chocolatey/bin/choco.exe
if [ -x "$choco" ]; then
  choco_installed=$(cd /mnt/c && "$choco" list --limit-output 2>/dev/null | tr -d '\r')
  for font in $(sed -nE 's/^ *- *\{ *choco: *([^, ]+),.*/\1/p' "$vars"); do
    row "$font" "$(awk -F'|' -v f="$font" 'tolower($1) == tolower(f) { print $2 }' <<<"$choco_installed")" latest
  done
fi

# so does the windows zellij, at the same pin as the linux one
if [ -x /mnt/c/Windows/System32/cmd.exe ]; then
  localappdata=$(cd /mnt/c && cmd.exe /c 'echo %LOCALAPPDATA%' 2>/dev/null | tr -d '\r')
  zellij_win="$(wslpath -u "$localappdata" 2>/dev/null)/Zellij/zellij.exe"
  row "zellij (windows)" "$( [ -x "$zellij_win" ] && cd /mnt/c && ver "$zellij_win" --version)" \
    "$(sed -nE 's/^ *- *\{ *name: *zellij,.*version: *([^ }]+).*/\1/p' "$vars")"
fi
