# AGENTS.md

## Repository Overview

This is a personal dotfiles repository for Arch Linux with Hyprland (Wayland compositor). The configuration follows a
modular architecture with a unified eggfriedrice theme generated from the eggfriedrice.nvim design system.

## Installation & Setup

**Installer:** `install.sh` runs the nine stages in `install/stages/` in order (01-packages, 02-theme, 03-symlinks,
04-shell, 05-services, 06-system, 07-snapshots, 08-migrations, 09-finalize). Package lists live in
`install/packages/*.txt`. Use `./install.sh --dry-run --yes` first; `--profile NAME|auto` picks or unpins the machine
profile, `--print-profile` shows it, `--no-upgrade`, `--skip=a,b` and `--quiet` exist for `dots-update`. Exit status 3
means a migration is still pending. Rerunning is idempotent. Helpers every stage uses (`run`, `try`, `note`,
`install_etc_file`, `profile_files`, ...) are in `install/utils.sh`.

**Machine profiles:** `machines/<profile>/` (desktop, laptop, thinkpad, framework, generic) holds everything
machine-specific: `hypr.lua` (monitors, config, setup, hypridle), `extends`, `packages.txt`, `aur.txt`, `services`,
`etc/`, `grub`, `system.sh`, `notes`, and the optional `keep.txt` that `dots-prune` reads and writes. `machines/index`
maps DMI strings to a profile; `install/machine.sh` and `hypr/machine.lua` resolve it identically (flag, pin in
`~/.config/dotfiles/profile`, DMI, battery -> laptop, else generic). Hostnames are `t` (desktop), `tt` (ThinkPad), `tf`
(Framework), but nothing may key on the hostname.

**Commands:** `bin/` is linked into `~/.local/bin` by stage 3. `bin/dots-update` (alias `up`) syncs both repos,
snapshots, upgrades packages and runs `install.sh --no-upgrade`. `bin/dots-snapshot` owns every snapper call (status,
pre, post, discard, create, list, rollback, undo, cleanup); it is a no-op on this ext4 desktop. `bin/dots-prune` (also
`up --prune`) offers the packages the lists do not account for, and records kept ones in `machines/<profile>/keep.txt`.
`bin/dots-sync --from|--to HOST` carries Claude Code's setup (both `~/.claude` and claudew's `~/.claude-work`, never the
login tokens) and the project roots between machines over SSH, never deleting or overwriting newer files; what it
carries is in `sync.conf`. `install/migrate.sh` runs and lists the one-off migrations in `install/migrations/`.
README.md documents all five.

**Zsh XDG Setup:** `~/.zshenv` is a symlink to `zsh/.zshenv`, which sets `ZDOTDIR="$HOME/.config/zsh"`.

**Hyprland Auto-Start:** `zsh/.zprofile` sources `zsh/session.zsh` (PATH, XDG dirs, EDITOR, VISUAL, BROWSER, TERMINAL),
hands those names to systemd and D-Bus activation, and execs Hyprland on a TTY1 login outside any graphical session. The
ssh agent is keychain (`zsh/env.zsh`): the first terminal after a boot asks for the efr passphrase.

**Bootstrap Process:**

- Zsh auto-installs Zinit plugin manager on first run (stage 4 runs that first shell)
- Neovim installs its plugins through the built-in `vim.pack` at their commits in `nvim/nvim-pack-lock.json`; stage 9
  runs it headless on every install (`install/nvim-sync.lua` also moves installed plugins to a pulled lockfile and
  builds the missing parsers in `nvim/lua/efr/parsers.lua`) and installs the Mason tools in `nvim/lua/efr/tools.lua`
  when any is missing
- Both use lazy-loading for optimal performance

## Key Architectural Patterns

### Modular Configuration Design

All major components use a source/import pattern to split configs into logical modules:

**Hyprland** - Lua config (0.55+ format), main config at `hypr/hyprland.lua` requires:

- `startup.lua` - Autostart (polkit agent, dunst, cliphist text watcher, awww with the remembered wallpaper, waybar at
  once (no start delay) logging to `~/.local/state/waybar.log`, the battery watcher, hypridle with the profile's config;
  Hyprland itself hands the session environment to systemd, pipewire is socket-activated)
- `env.lua` - Environment variables
- `windowrule.lua` - Window and layer rules
- `keybinds.lua` - Keyboard shortcuts
- `littlezen.lua` - Little Zen on SUPER+SHIFT+T (keybinds.lua requires it): sends Zen its own Alt+L, as Linux has no
  global shortcut, starting Zen first; a named rule puts it on the current workspace, and it is kept floating, never
  maximized, 1100x800 in the middle once it shows a page
- `eggfriedrice.lua` - symlink to the eggfriedrice.nvim Lua palette module (`extras/lua`); `require("eggfriedrice")`
  gives `.border`, `.alpha.<name>`, `.hex.<name>`
- `machine.lua` - resolves the machine profile and loads `machines/<profile>/hypr.lua` through the tracked
  `hypr/machines -> ../machines` link; `hyprland.lua` applies its monitors first and its config and `setup()` last

`hypr/hypridle.conf` (the desktop's lock-only idle; laptops use `machines/laptop/hypridle.conf`) and
`hypr/hyprlock.conf` belong to hypridle/hyprlock (separate tools, still hyprlang). Lua API reference:
`/usr/share/hypr/stubs/hl.meta.lua` (lua-ls picks it up via `hypr/.luarc.json`).

**Zsh** - `.zshrc` sources the modules in a plain loop, in order:

```bash
theme.zsh → env.zsh → aliases.zsh → options.zsh → efr.zsh → plugins.zsh → keybinds.zsh → prompt.zsh
```

`env.zsh` sources `session.zsh` first, the same file `.zprofile` reads before Hyprland starts; machine-only paths go in
the untracked `zsh/local.zsh`, which `session.zsh` sources. `options.zsh` selects the emacs keymap.

**Neovim** - Neovim 0.12, `vim.pack` and no plugin manager. `init.lua` requires the `lua/efr/config/` modules, the
theme, then `lua/efr/plugins/`:

- `lua/efr/config/` - options, keymaps, autocmds, diagnostics, ui (ui2), look (statusline, winbar and tabline wiring,
  their `Efr*` colours from palette roles, `:ThemeReload`)
- `lua/efr/pack.lua` - the loader: one `vim.pack.add` for every plugin; lazy ones load through `ensure()` from a key,
  command, event or filetype (`pack.key`, `pack.cmd`, `pack.on`, `pack.ft`); `build` runs after an update
- `lua/efr/plugins/` - one file per group (picker, treesitter, lsp, completion, format, lint, git, oil, harpoon,
  cmdline, colors), keys beside their plugin; `init.lua` lists the groups
- `lua/efr/util/` - statusline, winbar, tabline, buffers, copy, git, dashboard (a bare `nvim`: snacks loads on
  UIEnter and shows the eggfriedrice.code egg, `assets/egg.svg`, as a real image through the kitty graphics protocol,
  where TERM is ghostty, kitty or wezterm; a full screen clear deletes terminal images, so the egg is sent again after
  the terminal answers a query and a `:redraw`); `lua/efr/tools.lua` the Mason list;
  `lua/efr/theme.lua` puts the local eggfriedrice checkout on the runtimepath
- `after/lsp/<server>.lua` - one file per server's settings
- `<leader>?` opens the cheatsheet: every key the config maps with a `desc`, by the file that maps it
  (`lua/efr/util/keys.lua` notes them as they are set, so a new key needs only its `desc`)
- `nvim.old/` - the lazy.nvim config from before the rebuild (Dec 2026), run with `nvo` (`NVIM_APPNAME=nvim.old`); its
  plugins live in `~/.local/share/nvim.old`, its Mason dir is a link to the new config's

### XDG Base Directory Compliance

All configurations follow XDG specification defined in `zsh/session.zsh` (shared by shells and the graphical session):

- XDG_CONFIG_HOME: `~/.config`
- XDG_CACHE_HOME: `~/.cache`
- XDG_DATA_HOME: `~/.local/share`
- XDG_STATE_HOME: `~/.local/state`

## Package Managers & Dependencies

### Zsh - Zinit Plugin Manager

- Location: `~/.local/share/zinit/`
- Configuration: `zsh/plugins.zsh`
- Plugins use `zinit ice wait lucid` for delayed loading

Key plugins:

- Completions: zsh-completions
- Syntax: fast-syntax-highlighting
- Suggestions: zsh-autosuggestions
- Navigation: fzf-tab
- History: history-substring-search, history-search-multi-word
- Quality of Life: zsh-autopair, zsh-you-should-use
- CLI tools (fzf, eza, bat, starship) come from `install/packages`, not zinit

### Neovim - vim.pack

- Location: `~/.local/share/nvim/site/pack/core/opt/`
- Specs: the `lua/efr/plugins/*.lua` files, through `lua/efr/pack.lua`
- plugins pinned in `nvim/nvim-pack-lock.json` (tracked; `vim.pack.update()` rewrites it, stage 9 applies it)

### Mason - LSP/Tools Manager

`nvim/lua/efr/tools.lua` is a plain list (stage 9 reads it without starting nvim); missing tools install on the next
start, and headless through `MasonToolsInstallSync`. Every name must exist in the Mason registry:

**LSPs:** astro-language-server, basedpyright, css-lsp, emmet-language-server, eslint-lsp, gopls, html-lsp, json-lsp,
lua-language-server, oxlint, ruff, rust-analyzer, tailwindcss-language-server, vtsls, yaml-language-server, zls
**Formatters:** gofumpt, goimports, oxfmt, prettierd, shfmt, stylua **Linters:** golangci-lint,
golangci-lint-langserver, markdownlint, selene, shellcheck

Mason's `bin/` goes on PATH at start, so mason.nvim itself loads only for `:Mason` or an install. Not from Mason:
rustfmt comes with rustup, zig fmt with zig (pacman; zls stays on Mason, which follows zig's releases while Arch's zls
lags); oxfmt, oxlint, prettier and tsgo come from a project's `node_modules` first. Formatters are wired in
`plugins/format.lua` (conform.nvim) and linters in `plugins/lint.lua` (nvim-lint: selene, markdownlint, shellcheck; zsh
is not shellchecked).

## Common Commands

### Neovim Plugin Management

```bash
# Open Neovim and run:
:lua vim.pack.update()                              # review updates; :write applies them and the lockfile follows
:lua vim.pack.update(nil, { target = "lockfile" })  # back to the tracked commits
:Mason                                              # Open Mason UI for LSP/tools
:MasonUpdate                                        # Update Mason packages
ZR                                                  # restart Neovim (:restart), keeping the open files
```

### Zsh Plugin Management

```bash
# Zinit auto-installs on first run, update with:
zinit self-update    # Update Zinit itself
zinit update --all   # Update all plugins
```

### Hyprland

```bash
# Check a config without loading it (safe; a plain edit in ~/dotfiles reloads the live session)
Hyprland --verify-config --config <path>/hypr/hyprland.lua

# The Lua config manager rejects `hyprctl keyword`; dispatch takes hl.dsp.* Lua, eval runs Lua
hyprctl eval 'hl.config({ misc = { vrr = 0 } })'

# Utility scripts (in hypr/scripts/)
./scripts/volumecontrol.sh i|d|m      # Volume (capped at 100 percent) with an OSD
./scripts/brightnesscontrol.sh i|d    # Backlight on the panel, DDC/CI on an external monitor
./scripts/screensht full|area         # Screenshots
./scripts/screenrecord screen|area|stop|toggle
```

### Installer and theme checks

```bash
./install.sh --dry-run --yes          # every action, nothing changed
./install.sh --print-profile          # the machine profile and its source
install/migrate.sh --status           # migrations and their state
install/theme-apply.sh                # rebuild the derived theme caches after `make extras` in the theme repo
install/lint-colors.sh                # colour literals that bypass the palette
```

## Development Workflow

### Multi-Language Support

The Neovim configuration supports these languages with LSP, formatting and linting:

- **TypeScript/JavaScript** - one server per buffer, picked upward from it: the project's tsgo, else TypeScript 7's
  `tsc --lsp` (`tsc`), else vtsls; eslint where an eslint config exists, oxlint where an oxlint config exists
- **Astro, CSS, Tailwind, HTML, emmet** - astro (falls back to Mason's bundled TypeScript), cssls, tailwindcss, html,
  emmet_language_server, nvim-ts-autotag
- **Lua** - lua_ls, stylua, selene
- **Python** - basedpyright, ruff (lint, imports, format)
- **Go** - gopls, goimports, gofumpt, golangci-lint (golangci_lint_ls)
- **Rust** - rust_analyzer (clippy on save), rustfmt (rustup)
- **Zig** - zls, zig fmt
- **Shell** - shfmt, shellcheck (sh and bash)
- **JSON/YAML/Markdown** - jsonls, yamlls, markdownlint

Web files format on save only where the project asks for it: oxfmt where an oxfmt config is found upward, prettierd
where a prettier config is (the project's prettier only), nothing elsewhere inside a `package.json` or `.git` tree, and
oxfmt defaults for loose files. Rust, Go, Zig, Lua, shell and Python always format. `<leader>f` always formats,
`:FormatToggle` (`!` for every buffer) turns format on save off.

### Version Managers

**FNM (Fast Node Manager)** - the binary and the default Node are on PATH from `zsh/session.zsh`, so launchers and user
units find `node` too; `zsh/env.zsh` adds `fnm env --use-on-cd`:

- Auto-switches Node versions based on `.nvmrc` files
- Node 22 is the default the installer sets up

**PNPM** - from the repository package (pnpm 11 sets `PNPM_HOME` through `/etc/profile.d/pnpm.sh`)

**rustup** - the installer selects the nightly toolchain

## Important Configuration Details

### Monitors and other per-machine values

Configured in `machines/<profile>/hypr.lua`, never in the shared hypr files:

- Desktop: DP-1 (ASUS OLED, 2560x1440@240, bitdepth 10, coupled to `video=DP-1` in `machines/desktop/grub`) and HDMI-A-1
  (HP, landscape, SUPER+O flips it)
- Laptop layer: eDP-1 at scale 1 plus a catch-all rule for anything plugged in; the lid locks and blanks, and on AC the
  laptop keeps running (`machines/laptop/etc/systemd/logind.conf.d/10-lid.conf`)
- Framework: eDP-1 at scale 1.6 (VERIFY values are settled with `machines/framework/ARRIVAL.md`), gestures, lid handling
- Waybar on all outputs

### Migrations, updates and snapshots

- A change that must remove or replace something on machines that already ran an older version (a package, a config dir,
  an `/etc` file) is a new migration: `install/migrate.sh --new <slug>`, description on line 2, helpers from
  `install/utils.sh` and `install/migrate.sh` (`remove_packages`, `swap_package`, `remove_path`, `remove_etc_file`,
  `as_root`). Never edit a migration that has been pushed; delete one when the thing it removes is added back.
- Gate behaviour on `PROFILE` or on a capability (`has_battery`, `has_snapshots`, `has_pkg`), never on the hostname.
- `dots-update` is the only caller of `dots-snapshot pre/post/discard`; snap-pac covers ad-hoc pacman runs.
- State lives in `~/.local/state/dotfiles/` (`migrations`, `update/`, `install/` logs, `last-rollback`); the profile pin
  in `~/.config/dotfiles/profile`.

### Keyboard Layouts

Configured in `hypr/hyprland.lua`:

- US + Georgian layouts
- Caps Lock toggles between layouts

### Theme Consistency

All components use unified colors and typography:

- Source of truth: `~/p/eggfriedrice.nvim/lua/eggfriedrice/colors.lua` and `typography.lua` (Atkinson Hyperlegible Next
  Medium for UI, Cartograph CF for terminal text only, sizes xs 9, sm 10, md 11, lg 13); generated per-app files under
  its `extras/` (regenerate with `make extras` there, then run `install/theme-apply.sh` here)
- Hyprland and hyprlock: `hypr/eggfriedrice.lua` symlink and `source =` of `extras/hyprland` (colours and `$font_ui`)
- Neovim: eggfriedrice.nvim from the local checkout on the runtimepath (`nvim/lua/efr/theme.lua`, never through
  vim.pack); the statusline, winbar and tabline take their `Efr*` colours from `eggfriedrice.colors` roles
  (`nvim/lua/efr/config/look.lua`), and `:ThemeReload` re-reads the checkout
- Starship: the `[palettes.eggfriedrice]` block in `starship/starship.toml` is copied from `extras/starship` (re-paste
  after `make extras`; stage 4 warns on drift)
- Shell: `zsh/theme.zsh` sources `extras/zsh`, `zsh/env.zsh` sources `extras/fzf`, fast-syntax-highlighting uses
  `extras/fsh` via `fast-theme`
- waybar imports `extras/gtk` (colours, `font.css`); ghostty loads `extras/gtk` (colours, `typography.css`) as
  `gtk-custom-css` entries beside its `gtk.css` (Ghostty 1.4 loads them from memory, so `@import` cannot work); rofi
  imports `extras/rofi` (colours, launcher roles, `@font-ui-sm` and friends); dunst, bat, eza, btop, opencode and
  frameit link or include their extras
- GTK apps: `gtk-3.0/` and `gtk-4.0/` import `extras/adw` (named colors that recolor adw-gtk3 and libadwaita) plus
  `extras/gtk`; `gtk-3.0/thunar.css` styles Thunar; the UI font is the gsettings `font-name` stage 6 sets;
  `install/papirus-folders.sh` builds Papirus-Dark-eggfriedrice from `extras/papirus` (`install/theme-apply.sh` reruns
  it when needed)
- GRUB: `grub/theme.txt` and `grub/logo.svg` (the eggfriedrice.code egg) are templates that `install/grub-theme.sh`
  fills from `extras/palette` (colours, font.ui at its weight, font.mono as PF2 fonts, sizes scaled to the panel) and
  installs in `/boot/grub/themes/eggfriedrice`; stage 6 runs it when its stamp is stale, sets `GRUB_THEME`, installs
  `install/etc/grub.d/01_eggfriedrice` (the console background) and reruns grub-mkconfig. GRUB draws a progress bar at
  least 200x28 and a selection box's corners outside the item, hence the nine-piece PNGs it generates
- Every extra the dotfiles reference is listed in `THEME_REQUIRED_EXTRAS` (`install/utils.sh`); stage 2 and
  `dots-update` fail when one is missing. `install/lint-colors.sh` reports hex literals outside its allowlist.

### Git Workflow

The `.gitignore` excludes:

- Runtime files: `.zcompdump`, `.zsh_history`
- Logs and swap files
- Machine-local files: `ghostty/local`, `zsh/local.zsh`, the GTK state files apps write into the linked config dirs
  (`gtk-3.0/bookmarks`, `gtk-3.0/settings.ini`, `gtk-4.0/settings.ini`), `opencode/google-workspace.env`

`AGENTS.md` is tracked, and so is `CLAUDE.md`, a one-line `@AGENTS.md` import: edit `AGENTS.md`, never copy it. Keep
machine-local and runtime files out of the repo by adding them to `.gitignore`.

## System Requirements

- **OS:** Arch Linux
- **Display Server:** Wayland
- **Compositor:** Hyprland
- **Terminal:** Ghostty
- **Shell:** Zsh
- **Editor:** Neovim
- **Fonts:** Atkinson Hyperlegible Next (UI, the variable font, tracked in `fonts/`: the AUR is its only package),
  Cartograph CF (terminal, tracked in `fonts/`), JetBrainsMono Nerd Font (icons), Noto Color Emoji. The font picker's
  other UI candidates: Nunito (tracked in `fonts/`, Arch's ttf-nunito has no Medium), Inter (inter-font) and, from
  Google Fonts into `~/.local/share/fonts/eggfriedrice` by `hypr/scripts/font-picker --fetch` in stage 9, M PLUS Rounded
  1c, Google Sans Flex, Figtree, Rubik and Lexend. Georgian: no UI font has it, so
  `fontconfig/60-eggfriedrice-georgian.conf` (linked into `~/.config/fontconfig/conf.d` by stage 3) sends Georgian
  letters, and only them, to FiraGO (Medium in the UI, Regular in Chromium apps; Regular, Medium, SemiBold and Bold are
  fetched), GTK and Chromium apps and generic sans-serif, serif and Helvetica requests alike; English, digits and
  punctuation stay in the font the app asked for. It hides Noto Sans and Serif Georgian, whose noto-fonts rules would
  otherwise win generic requests. FiraGO comes from bBox Type's repository by the same `--fetch`; a Georgian-only font
  loses Chromium's character lookups, hence FiraGO
- **Additional tools:** waybar, dunst, rofi, awww, cliphist, hypridle, hyprlock, polkit-kde-agent, pipewire, Thunar

## Code Modification Guidelines

### When Editing Configurations

1. **Preserve modular structure** - Don't consolidate split configs back into monolithic files
2. **Maintain theme consistency** - New colours come from the eggfriedrice palette: add the role in the design system
   and regenerate the extras
3. **Follow XDG standards** - All new paths should use XDG environment variables
4. **Use lazy-loading** - New plugins should specify lazy-load conditions
5. **Update documentation** - If adding significant features, update README.md

### File Reference Patterns

- Hyprland config modules are pulled in with Lua `require("filename")` from `hyprland.lua`
- Zsh modules are sourced dynamically via the loop in `.zshrc`
- Neovim plugin groups are listed in `nvim/lua/efr/plugins/init.lua`
- Hyprland scripts are centralized in `hypr/scripts/` directory
- Keybinds live in `hypr/keybinds.lua`, machine-only ones in a profile's `setup()`; README.md has the table, keep it in
  step with both

### Plugin Management

**Adding new Neovim plugins:**

1. Add a spec (`src = pack.gh("owner/repo")`, `lazy`, `setup`, optional `deps` and `build`) to the group's file in
   `nvim/lua/efr/plugins/`, or a new file listed in `plugins/init.lua`
2. Lazy by default: load it from a key, command, event or filetype with `pack.key`, `pack.cmd`, `pack.on`, `pack.ft`
3. Restart (`ZR`): `vim.pack.add` installs it and adds it to `nvim-pack-lock.json`; commit both
4. Measure startup against the empty-file and Lua-file numbers before and after

**Adding new Zsh plugins:**

1. Add to `zsh/plugins.zsh` using Zinit syntax
2. Use `wait lucid` for non-essential plugins
3. Run `zinit update --all` to install

### Utility Scripts

Hyprland utility scripts live in `hypr/scripts/`:

- `battery-watcher.sh` (laptop battery: notices at 25 and 10 percent, suspend at 5 while discharging), started by
  `startup.lua`; it exits at once on a machine without a battery
- `brightnesscontrol.sh` (backlight or DDC/CI, serialized with flock) and `volumecontrol.sh`, both with an OSD
- `audio-output` (SUPER+SHIFT+H: the next default sink, skipping HDMI and jacks that report nothing plugged, with a
  notification; streams without a saved target follow the default through WirePlumber)
- `idle-suspend` (suspends only on battery; called by `machines/laptop/hypridle.conf`)
- `screensht`, `screenrecord` and `colorpicker`; `clipboard` (the cliphist picker on SUPER+V)
- `gamemode.sh` (animations, blur, gaps and rounding off and back, run by hand)
- `font-picker` (SUPER+SHIFT+F: sets font.ui in the theme's typography.lua and applies it live; `--fetch` is run by
  stage 9)
- `wallpaper-picker` (SUPER+SHIFT+W: `~/.wallpapers` as a rofi grid of cached thumbnails; sets the pick with awww and
  remembers it in `~/.local/state/dotfiles/wallpaper`; `--restore` sets it at login from startup.lua)
- `systemupdate.sh` (`up` opens dots-update in a Ghostty window, the launcher dots-update's messages point to)

When creating new scripts, place them in this directory and make them executable. Commands meant for a shell go in
`bin/` instead, which stage 3 links into `~/.local/bin`.
