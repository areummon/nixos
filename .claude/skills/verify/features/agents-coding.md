# Coding agents and global rules

Claude Code and Claude Desktop, OpenCode, omp (Oh My Pi), the Herdr app, Antigravity CLI (`agy`), and the shared `~/AGENTS.md` rules file.

Owners: `desktop/apps/agents/claude.nix`, `opencode.nix`, `omp.nix`, `herdr.nix`, `agents-md.nix`, and `home-manager/home.nix` for `antigravity-cli`. Claude Code, Claude Desktop, OpenCode, omp, Herdr and Antigravity CLI come from `pkgs.llm-agents` (the `llm-agents` overlay in `overlays/default.nix`). The Hermes packages come from there too; only its home-manager module comes from the `hermes-agent` flake (see agents-hermes.md).

## Sub-features

- `claude-packages`: `claude.nix` puts `claude` (`pkgs.llm-agents.claude-code`) and `claude-desktop` in `home.packages`. The packaged `claude` puts its own `bwrap` and `socat` on its PATH for the sandbox. `nodejs`, which its plugin hooks run on, is in `home-manager/home.nix`. Claude Code's settings in `~/.claude/` aren't managed by Nix.
- `claude-desktop-keyring`: `claude-desktop` is a `symlinkJoin` wrapper that adds `--password-store=gnome-libsecret`, because Electron only auto-detects the keyring on GNOME/KDE and otherwise falls back to the unencrypted "basic" store. The desktop entry `com.anthropic.Claude.desktop` runs the bare name `claude-desktop`, so the launcher hits the wrapper.
- `opencode-settings`: `~/.config/opencode/opencode.json` sets `model` and `small_model`.
- `omp`: `omp.nix` puts `omp` (`pkgs.llm-agents.omp`) in `home.packages`. Nix manages none of its settings; they live in `~/.omp/agent/`.
- `herdr`: `herdr.nix` puts `herdr-app` (the Herdr desktop app, `herdr-app.desktop`) and `herdr-core` in `home.packages`. The `herdr-app` wrapper already adds herdr-core to its own `PATH`; listing `herdr-core` too is what puts `hc` and `herdr-core` on the user's `PATH`.
- `antigravity`: `pkgs.llm-agents.antigravity-cli` in `home.packages` installs `agy`. Nix manages none of its settings.
- `agents-md`: `~/AGENTS.md` lists secrets that are off limits, folders that need asking first, and general conduct rules.

## How to get to it (user POV)

- Run `claude`, or open Claude from the launcher (`claude-desktop`).
- Run `opencode`.
- Run `omp`.
- Open Herdr from the launcher, or run `herdr-app` or `hc`.
- Run `agy`.
- OpenCode started anywhere under `~` picks up `~/AGENTS.md`. Claude Code does too, unless the working directory or a parent has a `CLAUDE.md`, `.claude/CLAUDE.md` or `CLAUDE.local.md` (`~/.claude/CLAUDE.md` doesn't count). omp skips it inside a git repo under `~`: its walk stops before the home directory, and its own global rules file is `~/.omp/agent/AGENTS.md`. Hermes reads from the git root down to the working directory, so it sees the file only when started in `~` itself.

## Driving it with verify

Preconditions: `$V build` after the edit. Below, `B="$(cat $($V run)/toplevel.path)/etc/profiles/per-user/moka"`.

- **Claude and Antigravity packages.** Run `command ls $B/bin/ | grep -xE 'agy|claude|claude-desktop'`, which lists all three.
- **Claude Desktop keyring.** Run `grep -c -- --password-store=gnome-libsecret $B/bin/claude-desktop` (gives `1`) and `grep ^Exec $B/share/applications/com.anthropic.Claude.desktop` (three lines, each starting with the bare `claude-desktop`).
- **Herdr packages.** Run `command ls $B/bin/ | grep -xE 'hc|herdr-app|herdr-core'`, which lists all three, and `grep ^Exec $B/share/applications/herdr-app.desktop` (`Exec=herdr-app`).
- **omp package.** Run `HOME=$(mktemp -d) $B/bin/omp --version`, which prints the version without touching `~/.omp`.
- **OpenCode.** `command ls $B/bin/ | grep -x opencode` finds the binary. For the model, run `$V diff-live .config/opencode/opencode.json`. Only `model` or `small_model` changes.
- **Global rules.** Run `$V diff-live AGENTS.md`. The rule text matches the edit.

## Gotchas

- `ls` is a zsh alias for eza, which prints the profile's symlinked binaries as `name -> target`, so `ls ... | grep -x` matches nothing. Use `command ls`.
- Dropping the `claude-desktop` wrapper, or giving the desktop entry an absolute store path, silently moves Claude Desktop back to the "basic" password store.
- OpenCode gets no API key from the environment. The default models are the free Zen `opencode/deepseek-v4.1-flash-free` (no login), and OpenRouter models use the key OpenCode saved in `~/.local/share/opencode/auth.json` (`opencode auth list`).
- `~/AGENTS.md` is a home-manager symlink. Editing it in place fails, so edit `agents-md.nix` instead.
- This repo's own Claude Code settings live outside Nix in `~/.claude/` (for example `pstack-models.md`), not in this flake.
