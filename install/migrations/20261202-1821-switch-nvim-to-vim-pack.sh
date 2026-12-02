#!/usr/bin/env bash
# Hand Neovim's dirs to the vim.pack config, keep the lazy.nvim one runnable as nvim.old
#
# On 2026-12-02 nvim-next/ became nvim/ and the lazy.nvim config moved to nvim.old/ (run it with
# NVIM_APPNAME=nvim.old, alias nvo). The old config's plugins, lazy state and history move to its
# own dirs; its parsers are copied, since the new config builds the same ones in the same place;
# its Mason dir becomes a link to the new config's, one download for both, so no Mason package is
# removed while nvim.old exists. Shada and undo files stay where they are. On the machine where
# the new config was built beside the old one, its plugins, parsers, shada, undo files and plugin
# data move from the nvim-next dirs into the nvim ones, and the nvim-next dirs and link go.

data=${XDG_DATA_HOME:-$HOME/.local/share}
state=${XDG_STATE_HOME:-$HOME/.local/state}
cache=${XDG_CACHE_HOME:-$HOME/.cache}
kept=0

# move SRC DEST: nothing when SRC is absent, a warning (and SRC kept, so the nvim-next dirs stay)
# when DEST is taken
move() {
    if [[ ! -e "$1" && ! -L "$1" ]]; then
        return 0
    fi
    if [[ -e "$2" || -L "$2" ]]; then
        warn "Kept $1: $2 already exists"
        kept=1
        return 0
    fi
    info "Moving $1 -> $2"
    run mkdir -p "$(dirname "$2")"
    run mv -- "$1" "$2"
}

# the lazy.nvim config's own data, for nvim.old
if [[ -d "$data/nvim/lazy" ]]; then
    move "$data/nvim/lazy" "$data/nvim.old/lazy"
    move "$data/nvim/harpoon.json" "$data/nvim.old/harpoon.json"
    move "$data/nvim/telescope_history" "$data/nvim.old/telescope_history"
    move "$state/nvim/lazy" "$state/nvim.old/lazy"
    for dir in parser parser-info queries; do
        if [[ -d "$data/nvim/site/$dir" && ! -e "$data/nvim.old/site/$dir" ]]; then
            info "Copying $data/nvim/site/$dir -> $data/nvim.old/site/$dir"
            run mkdir -p "$data/nvim.old/site"
            run cp -a -- "$data/nvim/site/$dir" "$data/nvim.old/site/$dir"
        fi
    done
    if [[ -d "$data/nvim/mason" && ! -e "$data/nvim.old/mason" && ! -L "$data/nvim.old/mason" ]]; then
        info "Linking $data/nvim.old/mason -> ../nvim/mason"
        run mkdir -p "$data/nvim.old"
        run ln -s ../nvim/mason "$data/nvim.old/mason"
    fi
else
    success "No lazy.nvim data in $data/nvim"
fi

# the new config's data from its nvim-next days (the desktop only)
if [[ -d "$data/nvim-next" || -d "$state/nvim-next" ]]; then
    # its parsers are the current build; the old ones were copied for nvim.old above
    for dir in parser parser-info queries; do
        if [[ -d "$data/nvim-next/site/$dir" ]]; then
            remove_path "$data/nvim/site/$dir"
            move "$data/nvim-next/site/$dir" "$data/nvim/site/$dir"
        fi
    done
    move "$data/nvim-next/site/pack" "$data/nvim/site/pack"
    move "$data/nvim-next/harpoon" "$data/nvim/harpoon"
    move "$data/nvim-next/snacks" "$data/nvim/snacks"
    # history and marks: the newer ones; undo files: both sets, the newer copy of a file wins
    if [[ -e "$state/nvim-next/shada" ]]; then
        remove_path "$state/nvim/shada"
        move "$state/nvim-next/shada" "$state/nvim/shada"
    fi
    if [[ -d "$state/nvim-next/undo" ]]; then
        info "Merging $state/nvim-next/undo into $state/nvim/undo"
        run mkdir -p "$state/nvim/undo"
        run cp -a -u -- "$state/nvim-next/undo/." "$state/nvim/undo/"
    fi
    if [[ -e "$state/nvim-next/blink" ]]; then
        remove_path "$state/nvim/blink"
        move "$state/nvim-next/blink" "$state/nvim/blink"
    fi
    if ((kept)); then
        warn "Left the nvim-next dirs in place: they still hold something kept above"
    else
        remove_path "$data/nvim-next" "$state/nvim-next" "$cache/nvim-next"
    fi
fi
if [[ -L "$HOME/.config/nvim-next" ]]; then
    remove_path "$HOME/.config/nvim-next"
fi
