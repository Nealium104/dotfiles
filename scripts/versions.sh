#!/usr/bin/env bash

# Print the installed version of everything the playbook manages next to the
# version it's pinned to (or "latest" when it isn't pinned). Changes nothing.

repo="$(dirname "$(dirname "$(readlink -f "$0")")")"
vars="$repo/ansible/group_vars/all.yml"

PATH="$HOME/.local/share/mise/shims:$HOME/.local/bin:$HOME/.cargo/bin:$PATH"

# value of a top-level `key: value` line in group_vars, without a leading v
pin() { awk -F': *' -v k="$1" '$1 == k { sub(/^v/, "", $2); print $2 }' "$vars"; }

# a top-level list in group_vars, one entry a line, without comments
list() { awk -v k="$1:" '$1 == k { on = 1; next } on && /^ *- / { print $2; next } on && /^ *#/ { next } on { exit }' "$vars"; }

# first thing that looks like a version number in a command's output
ver() { "$@" 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n1; }

if command -v pacman >/dev/null; then
  package_ver() { pacman -Q "$1" 2>/dev/null | cut -d' ' -f2; }
  packages=$(list pacman_packages)
else
  package_ver() { dpkg-query -W -f '${Version}' "$1" 2>/dev/null; }
  packages=$(list apt_packages)
fi

row() {
  local tool=$1 installed=$2 wanted=$3 note=
  if [ -z "$installed" ]; then
    installed=- note=missing
  elif [ "$wanted" != latest ] && [[ "$installed" != ${wanted%x}* ]]; then
    note=differs
  fi
  printf '%-32s %-32s %-10s %s\n' "$tool" "$installed" "$wanted" "$note"
}

printf '%-32s %-32s %-10s\n' TOOL INSTALLED WANTED

row mise "$(ver mise --version)" "$(pin mise_version)"

# everything in mise's config, conf.d included. from $HOME, so a project's
# own mise.toml doesn't get a say
if command -v mise >/dev/null; then
  while IFS=$'\t' read -r tool installed wanted; do
    [ "$wanted" = stable ] && wanted=latest
    row "$tool" "$installed" "$wanted"
  done < <(cd "$HOME" && mise ls --global --json 2>/dev/null |
    jq -r 'to_entries[] | .key as $k | .value[] | [$k, (if .installed then .version else "" end), .requested_version] | @tsv')
fi

row rustc "$(ver rustc --version)" latest
row rust-analyzer "$(ver rust-analyzer --version)" latest
row ansible-core "$(ver ansible --version)" latest
row composer "$(ver composer --version)" latest
row tpm "$(git -C "$HOME/.tmux/plugins/tpm" log -1 --format='%h %cs' 2>/dev/null)" latest

for package in $packages; do
  row "$package" "$(package_ver "$package")" latest
done

# windows-side apps and nerd fonts live under scoop on WSL
if [ -x /mnt/c/Windows/System32/cmd.exe ]; then
  userprofile=$(cd /mnt/c && cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')
  scoop_apps="$(wslpath -u "$userprofile" 2>/dev/null)/scoop/apps"
  if [ -d "$scoop_apps" ]; then
    scoop_ver() {
      local manifest="$scoop_apps/${1,,}/current/manifest.json"
      [ -r "$manifest" ] && jq -r '.version // empty' "$manifest" 2>/dev/null
    }
    for pkg in $(list scoop_packages); do
      row "$pkg (windows)" "$(scoop_ver "$pkg")" latest
    done
    for font in $(sed -nE 's/^ *- *\{ *scoop: *\[([^]]+)\],.*/\1/p' "$vars" | tr ',' '\n' | tr -d ' '); do
      row "$font" "$(scoop_ver "$font")" latest
    done
  fi
fi
