# Shell and terminal

zsh (vi mode, autosuggestions, syntax highlighting, fzf/eza/zoxide/direnv) with a starship prompt, kitty (everforest dark hard), zellij with agent layouts, and neovim running LazyVim. zsh's login profile also starts the Hyprland session.

Owners: `desktop/shell/zsh.nix`, `desktop/shell/starship.nix`, `desktop/apps/kitty/kitty.nix`, `desktop/apps/zellij/zellij.nix`, `desktop/apps/neovim/` (`neovim.nix`, which generates `init.lua`, and `lua/plugins/nixos.lua`), direnv in `home-manager/home.nix`, `fd` (used by `sd` and LazyVim's file picker) in `desktop/apps/fd/fd.nix`. Login shell: `users.users.moka.shell` in `nixos/configuration.nix`.

## Sub-features

- `zsh-aliases`: `update` (`nh os switch`; `programs.nh.flake` points it at this repo), `sd` (fzf cd), `fd` (`fd --hidden`).
- `zsh-keys`: vi mode, history prefix search on Up/Down, `^E` end-of-line.
- `zsh-login`: `profileExtra` runs `exec systemd-cat -t uwsm_start uwsm start default` on TTY login when `uwsm check may-start && uwsm select` succeeds.
- `zsh-integrations`: eza replaces `ls` (plus `ll`, `la`, `lla`, `lt`), zoxide adds `z`/`zi`, fzf adds Ctrl-R, Ctrl-T, and Alt-C, and direnv loads with nix-direnv. History is in `~/.local/share/zsh/history`.
- `starship`: `~/.config/starship.toml`.
- `kitty`: `~/.config/kitty/kitty.conf`.
- `zellij`: `~/.config/zellij/` holds `config.kdl`, the everforest theme, and the layouts `claude` and `agy`, each with that agent on the left and lazygit plus `hunk diff --watch` on the right. Nothing starts it automatically.
- `neovim`: LazyVim with its default keys. `vi`/`vim` alias to nvim. Leader is Space, localleader `\`. Nix links only `~/.config/nvim/init.lua` and `lua/plugins/nixos.lua`; lazy.nvim, LazyVim, and everforest load from the store, and lazy.nvim clones every other plugin into `~/.local/share/nvim/lazy`. Mason is off, so tools come from `extraPackages`: tinymist, lua-language-server, nixd, basedpyright, stylua, shfmt, ripgrep, gcc, and tree-sitter. rust_analyzer, hls, clangd, and zls are enabled too, but start only when their binary is on PATH, for example from a direnv devshell.

## How to get to it (user POV)

- Open kitty (SUPER+Q). zsh loads `~/.zshrc`, and the prompt is starship.
- Run `nvim`.
- Run `zellij --layout claude` (or `agy`) in a git repo.

## Driving it with verify

Preconditions: `$V build` after the edit.

- **zsh.** Run `$V diff-live .zshrc`. Then `zsh -n "$(cat $($V run)/home-files.path)/.zshrc"` exits 0, which is a syntax check only.
- **Login hook.** Run `$V diff-live .zprofile`.
- **Prompt.** Run `$V diff-live .config/starship.toml`.
- **kitty.** Run `$V diff-live .config/kitty/kitty.conf`. For a theme change, `test -f "$(sed -n 's/^include //p' "$(cat $($V run)/home-files.path)/.config/kitty/kitty.conf")"` exits 0 when the theme exists.
- **fd ignore.** Run `$V diff-live .config/fd/ignore`.
- **zellij.** Run `ZELLIJ_CONFIG_DIR=$(cat $($V run)/home-files.path)/.config/zellij zellij setup --check | grep 'CONFIG FILE'`, which ends in `Well defined.`, and `$V diff-live` on `.config/zellij/layouts/claude.kdl`, `layouts/agy.kdl` and `themes/everforest-dark-hard.kdl`.
- **git, gh and direnv.** Run `$V diff-live .config/git/config` (identity, and `gh auth git-credential` as the credential helper) and `$V diff-live .config/direnv/lib/hm-nix-direnv.sh`.
- **neovim Lua.** Run `$V ls .config/nvim`, which lists `init.lua` and `lua/plugins/nixos.lua`, then `$V diff-live` on each.
- **neovim loads.** Run the built config on a scratch copy of the plugins (about 125 MB), so nothing touches the real nvim state and git can't reach the network:

  ```bash
  T=$(mktemp -d); mkdir -p $T/data/nvim $T/state $T/cache
  cp -a ~/.local/share/nvim/{lazy,site,lazy-lock.json} $T/data/nvim/
  XDG_CONFIG_HOME=$(cat $($V run)/home-files.path)/.config XDG_DATA_HOME=$T/data XDG_STATE_HOME=$T/state \
  XDG_CACHE_HOME=$T/cache GIT_ALLOW_PROTOCOL=none timeout 60 nvim --headless \
    +'lua vim.wait(1500); io.write(vim.inspect({vim.g.colors_name, vim.g.maplocalleader, vim.fn.maparg(" ff","n",false,true).desc, LazyVim.has("mason.nvim")}))' +qa 2>&1
  rm -rf $T
  ```

  It prints only `{ "everforest", "\\", "Find Files (Root Dir)", false }`. Any other line, such as `Failed to load`, is an error. nvim exits 0 either way, so judge by the output. The `nvim` on PATH is the live one; after a neovim bump, use the one in the built profile.

## Gotchas

- The `update` alias (`nh os switch`) is how the user applies changes, after updating the flake. Agents must never run it.
- Home paths start with a dot (`.zshrc`). XDG files are under `.config/`.
- `nvim/lua` is a `recursive = true` source, linked file by file from git-tracked files. A new untracked Lua file is silently missing; check `$V doctor`.
- `init.lua` has no repo file: home-manager generates it from `programs.neovim.initLua`.
- The plugins lazy.nvim clones, their lockfile (`~/.local/share/nvim/lazy-lock.json`), and `:LazyExtras` choices aren't in the closure, so a build can't prove a plugin version, and a first launch needs the network.
- `ls` is aliased to `eza`, so `ls -l` flags behave differently in scripts run from an interactive zsh. Use `stat` or `command ls`.
- `font.name = "MesloLG"` matches no installed family (they're `MesloLGS Nerd Font` and its siblings), so kitty draws DejaVu Sans Mono through fontconfig's fallback. To see what a running kitty really loaded, run `grep -oE '/[^ ]+\.(ttf|otf|ttc)$' /proc/$(pgrep -o -x .kitty-wrapped)/maps | sort -u`.
- kitty's theme is checked by the `checkKittyTheme` activation step, which runs at switch time, not build time. A misspelled `themeFile` builds fine, so check the included path with the kitty step above.
