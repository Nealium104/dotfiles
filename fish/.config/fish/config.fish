# PATH (fish_add_path deduplicates automatically)
fish_add_path -a "$HOME/go/bin" # what `go install` builds
fish_add_path -p "$HOME/.opencode/bin"
fish_add_path -p "$HOME/.cargo/bin" # rustup, and what `cargo install` builds
fish_add_path -p "$HOME/.local/bin"
# mise's tools, for fish run without a terminal. interactive shells put mise
# ahead of these below
if set -q XDG_DATA_HOME
    fish_add_path -p "$XDG_DATA_HOME/mise/shims"
else
    fish_add_path -p "$HOME/.local/share/mise/shims"
end

# Local, machine-specific settings
if test -f ~/.config/fish/config.local.fish
    source ~/.config/fish/config.local.fish
end

# Ansible hard-fails if this points at a missing file
if test -f "$HOME/bin/vaultpw.sh"
    set -gx ANSIBLE_VAULT_PASSWORD_FILE "$HOME/bin/vaultpw.sh"
end

if set -q WSL_DISTRO_NAME
    set -gx VAGRANT_DEFAULT_PROVIDER libvirt
end

set -gx EDITOR nvim
set -gx WEZTERM_CONFIG_FILE ~/.config/wezterm/wezterm.lua
set -gx ANSIBLE_SSH_ARGS '-o ControlMaster=auto -o ControlPersist=60s -o ServerAliveInterval=5'
set -gx COLORTERM truecolor
if set -q ZELLIJ; and not set -q TERM_PROGRAM
    set -gx TERM_PROGRAM zellij
end

if command -q wsl-open
    set -gx BROWSER wsl-open
end

if status is-interactive
    set -g fish_greeting

    # Default Zellij panes to ~/workspaces (config.kdl's default_cwd expands ~
    # on Windows under zellij.exe, so handle it here for both WSL and Linux).
    if set -q ZELLIJ; and test -d ~/workspaces
        if test "$PWD" = "$HOME"; or string match -q '/mnt/c*' -- "$PWD"
            cd ~/workspaces
        end
    end

    # eza aliases & abbreviations
    if command -q eza
        alias ls='eza'
        abbr -a ll 'eza -l --git'
        abbr -a la 'eza -la --git'
        abbr -a tree 'eza --tree'
    end

    if command -q keepassxc-cli
        abbr -a kp keepassxc-cli
    end

    # mise puts each tool at its pinned version on PATH, and switches to a
    # project's own versions on cd into it (mise.toml, .nvmrc, .node-version)
    if command -q mise
        mise activate fish | source
    end

    # fzf: ctrl-r history, ctrl-t files, alt-c directories
    if command -q fzf
        if command -q fd
            set -gx FZF_DEFAULT_COMMAND 'fd --type f --hidden --exclude .git'
            set -gx FZF_CTRL_T_COMMAND "$FZF_DEFAULT_COMMAND"
            set -gx FZF_ALT_C_COMMAND 'fd --type d --hidden --exclude .git'
        end
        # Catppuccin Macchiato, transparent background
        set -gx FZF_DEFAULT_OPTS "\
--color=bg+:#363a4f,spinner:#f4dbd6,hl:#ed8796 \
--color=fg:#cad3f5,header:#ed8796,info:#c6a0f6,pointer:#f4dbd6 \
--color=marker:#b7bdf8,fg+:#cad3f5,prompt:#c6a0f6,hl+:#ed8796 \
--color=selected-bg:#494d64,border:#6e738d,label:#cad3f5"
        if command -q bat
            set -gx FZF_CTRL_T_OPTS "--preview 'bat --color=always --style=numbers --line-range=:200 {}'"
        end
        fzf --fish | source
    end

    if command -q starship
        starship init fish | source
    end

    # Once per terminal, not in every tmux pane
    if not set -q TMUX; and command -q fastfetch
        fastfetch
    end

    if command -q zoxide
        zoxide init fish | source
    end

    # `f` suggests a fix for the last command
    if command -q pay-respects
        pay-respects fish | source
    end

    # After everything that touches the prompt
    if command -q direnv
        direnv hook fish | source
    end
end
