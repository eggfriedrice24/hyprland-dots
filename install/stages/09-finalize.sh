#!/usr/bin/env bash
# Stage 9: Fonts, directories, toolchains, external installers, final notes

info "=== Stage 9: Finalize ==="

# The UI fonts the font picker (SUPER+SHIFT+F) offers that have no usable Arch package come from
# Google Fonts into ~/.local/share/fonts/eggfriedrice, and FiraGO, the font fontconfig/ sends Georgian
# letters to, from bBox Type's repository; only missing files are fetched, so a rerun with all of them
# present is offline and quick. Optional: without network the picker lists fewer, and Georgian falls
# back to whatever other Georgian font is installed.
try "picker UI fonts (Google Fonts) and FiraGO for Georgian" "${DOTFILES_DIR}/hypr/scripts/font-picker" --fetch

# Cartograph CF is linked into ~/.local/share/fonts in stage 3; make fontconfig see it
if fc-match 'Cartograph CF' 2>/dev/null | grep 'Cartograph' >/dev/null; then
    success "Cartograph CF visible to fontconfig"
else
    info "Rebuilding font cache..."
    run fc-cache -f
fi

# XDG user directories (keybinds and scripts use Videos, Pictures, Downloads)
if [[ -f "$HOME/.config/user-dirs.dirs" ]]; then
    success "XDG user directories configured"
else
    info "Creating XDG user directories..."
    run xdg-user-dirs-update
fi

# Directories the configs expect to exist
for dir in "$HOME/Pictures/Screenshots" "$HOME/.local/bin" "$HOME/.local/state/zsh"; do
    if [[ -d "$dir" ]]; then
        success "Directory exists: $dir"
    else
        info "Creating: $dir"
        run mkdir -p "$dir"
    fi
done

# Hyprland scripts executable (git tracks the mode; this covers copies made without it)
scripts_dir="${DOTFILES_DIR}/hypr/scripts"
if [[ -d "$scripts_dir" ]]; then
    mapfile -d '' not_executable < <(find "$scripts_dir" -maxdepth 1 -type f ! -perm -u+x -print0)
    if ((${#not_executable[@]})); then
        run chmod +x "${not_executable[@]}"
    fi
    success "Hyprland scripts are executable"
fi

# Rust: rustup ships no toolchain until one is selected
if has_cmd rustup; then
    if rustup show active-toolchain &>/dev/null; then
        success "Rust toolchain: $(rustup show active-toolchain 2>/dev/null | cut -d' ' -f1)"
    else
        info "Installing the nightly Rust toolchain..."
        try "rustup default nightly" rustup default nightly
    fi
fi

# Node via fnm (versions live in ~/.local/share/fnm)
if has_cmd fnm; then
    if fnm list 2>/dev/null | grep 'default' >/dev/null; then
        success "fnm default Node: $(fnm list 2>/dev/null | grep 'default' | awk '{print $2}')"
    else
        info "Installing Node 22 via fnm..."
        try "fnm install 22" fnm install 22
        try "fnm default 22" fnm default 22
    fi
else
    warn "fnm not found, no Node version installed"
fi

# Neovim, headless: plugins at their commits in the tracked nvim/nvim-pack-lock.json on every run
# (a start installs the missing ones, install/nvim-sync.lua moves the rest to a pulled lockfile and
# builds the treesitter parsers in nvim/lua/efr/parsers.lua that are missing), then the Mason
# tools in nvim/lua/efr/tools.lua when any is missing. Both end with a check that
# exits 1 while something is missing, since a failed clone or download leaves nvim's own exit
# status at 0. vim.pack rewrites the lockfile when a clone fails: the tracked one is put back.
if has_cmd nvim neovim; then
    nvim_lock="$DOTFILES_DIR/nvim/nvim-pack-lock.json"
    if [[ "${DRY_RUN:-0}" == "1" ]]; then
        dry "nvim --headless: install missing plugins and move the rest to nvim-pack-lock.json"
    else
        info "Neovim plugins from nvim-pack-lock.json (headless)..."
        lock_copy="$(mktemp)"
        cp -- "$nvim_lock" "$lock_copy"
        try "Neovim plugins (start nvim; then :lua vim.pack.update(nil, { target = 'lockfile' }))" \
            timeout 900 nvim --headless "+luafile $DOTFILES_DIR/install/nvim-sync.lua" </dev/null
        if ! cmp -s -- "$lock_copy" "$nvim_lock"; then
            warn "vim.pack rewrote nvim-pack-lock.json (a failed clone?): restoring the tracked one"
            cp -- "$lock_copy" "$nvim_lock"
        fi
        rm -f -- "$lock_copy"
    fi
    # the tool list is a plain Lua table: read it without starting nvim
    mason_dir="${XDG_DATA_HOME:-$HOME/.local/share}/nvim/mason"
    mason_missing=0
    while read -r tool; do
        [[ -d "$mason_dir/packages/$tool" ]] || mason_missing=1
    done < <(grep -oE '^\s*"[a-z0-9-]+"' "$DOTFILES_DIR/nvim/lua/efr/tools.lua" | tr -d ' \t"')
    if ((! mason_missing)); then
        success "Mason tools installed ($mason_dir/packages)"
    else
        info "Installing Mason tools (headless)..."
        try "Mason tools (start nvim and run :MasonToolsInstallSync)" \
            timeout 1200 nvim --headless "+lua require('efr.pack').ensure('mason-tool-installer.nvim')" \
            +MasonToolsInstallSync \
            "+lua for _, n in ipairs(require('efr.tools')) do if not vim.uv.fs_stat(vim.env.MASON .. '/packages/' .. n) then vim.cmd.cquit() end end" \
            +qa </dev/null
    fi
fi

# Claude Code (installs into ~/.local/bin)
if command -v claude &>/dev/null; then
    success "Claude Code already installed: $(claude --version 2>/dev/null)"
else
    info "Installing Claude Code..."
    # pipefail: a failed download must fail the step, not feed bash an empty script
    try "Claude Code installer" bash -c 'set -o pipefail; curl -fsSL https://claude.ai/install.sh | bash'
fi

# OpenCode: the Google Workspace MCP credentials are gitignored, seed the file from the example
oc_env="${DOTFILES_DIR}/opencode/google-workspace.env"
if [[ -f "$oc_env" ]]; then
    success "opencode/google-workspace.env present"
elif [[ -f "$oc_env.example" ]]; then
    info "Seeding opencode/google-workspace.env from the example (fill in your credentials)"
    run cp "$oc_env.example" "$oc_env"
    run chmod 600 "$oc_env"
fi

# Flatpak apps
if has_cmd flatpak; then
    if ! flatpak remotes --columns=name 2>/dev/null | grep -x 'flathub' >/dev/null; then
        info "Adding the flathub remote..."
        try "flatpak remote-add flathub" sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    fi
    if flatpak info com.stremio.Stremio &>/dev/null; then
        success "Stremio flatpak installed"
    else
        info "Installing Stremio (flatpak)..."
        try "flatpak install com.stremio.Stremio" sudo flatpak install -y --noninteractive flathub com.stremio.Stremio
    fi
fi

success "=== Stage 9: Complete ==="
# --quiet (dots-update): only what went wrong; the caller prints its own summary and notes
if [[ "${QUIET:-0}" != "1" ]]; then
    echo
    info "Installation complete. Reboot and log in on TTY1 to start Hyprland."
    echo
fi
if ((${#AUR_FAILED[@]})); then
    warn "These AUR packages failed to build; install them by hand: ${AUR_HELPER:-yay} -S ${AUR_FAILED[*]}"
    echo
fi
if ((${#FAILED[@]})); then
    warn "These optional steps failed; rerun the installer or do them by hand:"
    printf '  - %s\n' "${FAILED[@]}"
    echo
fi
# Stage 8 leaves a failed migration pending; install.sh exits 3 because of it
if [[ "${MIGRATION_FAILED:-}" == "locked" ]]; then
    warn "Migrations did not run: another run held the lock. Run them later: ${DOTFILES_DIR/#$HOME/\~}/install/migrate.sh"
    echo
elif [[ -n "${MIGRATION_FAILED:-}" ]]; then
    warn "Migration ${MIGRATION_FAILED} failed and is still pending, with any after it. After fixing the cause: ${DOTFILES_DIR/#$HOME/\~}/install/migrate.sh"
    echo
fi
# shellcheck disable=SC2153 # NOTES is filled by note() in install/utils.sh
if ((${#NOTES[@]})) && [[ -z "${DOTS_NOTES_FILE:-}" ]]; then
    warn "Before this run's changes are all in effect:"
    printf '  - %s\n' "${NOTES[@]}"
    echo
fi
if [[ "${QUIET:-0}" != "1" ]]; then
    info "Manual steps the installer does not cover (details in README.md):"
    echo "  - restore ~/.ssh (keys and config) and ~/.gitconfig, then: gh auth login"
    echo "  - tailscale up"
    echo "  - pair Bluetooth devices with bluetoothctl"
    echo "  - default apps: xdg-mime default zen.desktop x-scheme-handler/http (full list in README.md)"
    echo "  - fill in opencode/google-workspace.env; paste the Slack theme from ~/p/eggfriedrice.nvim/extras/slack"

    # Machine profile notes (machines/<layer>/notes): every line that is not a comment is a manual step
    mapfile -t note_files < <(profile_files notes)
    for notes in "${note_files[@]}"; do
        mapfile -t note_lines < <(sed 's/^[[:space:]]*//; /^#/d; /^$/d' "$notes")
        if ((${#note_lines[@]})); then
            echo
            info "For the $(layer_of "$notes") profile:"
            printf '  - %s\n' "${note_lines[@]}"
        fi
    done
fi
