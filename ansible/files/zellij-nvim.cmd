@echo off
rem Scrollback editor shim for Windows-native zellij.exe: converts Windows
rem temp file paths to WSL paths and opens them in WSL nvim.
wsl.exe -- bash -lc 'args=(); for a in "$@"; do case "$a" in +*) args+=("$a") ;; *) args+=("$(wslpath -u "$a")") ;; esac; done; exec nvim "${args[@]}"' _ %*
