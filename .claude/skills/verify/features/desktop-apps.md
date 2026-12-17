# Desktop apps

Firefox (profile `moka` with forced search engines, privacy and telemetry prefs, a fixed toolbar, and browserpass), VS Code (extensions stay mutable), mpv (SDR tone-mapping for HDR video), LearnHarness (a pinned upstream AppImage), ShotDrop (sends screenshots to the iPad), and apps installed with no module config.

Owners: `desktop/apps/firefox/firefox.nix`, `desktop/apps/vscode/vscode.nix`, `desktop/apps/mpv/mpv.nix`, `desktop/apps/learnharness/learnharness.nix`, imported from `desktop/apps/default.nix`. ShotDrop (`services.shotdrop`, module from the `shotdrop` flake input) and the plain packages are in `home-manager/home.nix`.

## Sub-features

- `firefox-profile`: `programs.firefox` with `configPath` under XDG, so the profile lives at `~/.config/mozilla/firefox/moka/` (`user.js`, `search.json.mozlz4`) with `~/.config/mozilla/firefox/profiles.ini`, not under `~/.mozilla`. Search is forced: Google by default, DuckDuckGo in private windows, Bing hidden. `user.js` holds the startup, new-tab, telemetry, and `browser.uiCustomization.state` toolbar prefs.
- `firefox-browserpass`: `programs.browserpass` writes `~/.mozilla/native-messaging-hosts/com.github.browserpass.native.json`. `browsers` is left at its default, so LibreWolf, Brave, Chrome, Chromium, and Vivaldi get the same host file in their own config dirs.
- `firefox-mime`: Home Manager writes `~/.config/mimeapps.list` (`xdg.mimeApps.enable`, in `firefox.nix`). It maps `text/html`, `text/xml`, `x-scheme-handler/http`, and `x-scheme-handler/https` to `firefox.desktop`, PNG and JPEG to gThumb, and `x-scheme-handler/claude-cli` to Claude Code's URL handler.
- `vscode`: `programs.vscode` with `mutableExtensionsDir = true` and extension update checks on. The only generated file is `~/.vscode/extensions/.extensions-immutable.json`.
- `mpv`: `~/.config/mpv/mpv.conf` sets `tone-mapping=bt.2390`, `target-prim=bt.709`, `target-trc=bt.1886`, `hdr-compute-peak=no`, and `video-output-levels=full`. Home-manager writes each value length-prefixed, as `tone-mapping=%7%bt.2390`, so grep for the key, not the literal `key=value`.
- `learnharness`: `appimageTools.wrapType2` over the GitHub release AppImage (version and hash pinned in the file). The AppImage's `.desktop` file is installed as `learnharness.desktop` with `Exec=AppRun` rewritten to `learnharness`, plus its icons.
- `shotdrop`: `shotdrop.service` (`shotdrop daemon`) watches `~/Pictures/Screenshots`, where `HYPRSHOT_DIR` puts SUPER+SHIFT+A captures, and arms each new image for 20 seconds. SUPER+SHIFT+I (`shotdrop trigger`) sends the armed image over LocalSend to the device in `localsend.target_name`. The web receiver is off. Settings land in `~/.config/shotdrop/config.toml`.
- `home-packages`: `home.packages` adds Anki, Obsidian, zathura, sioyek, Proton VPN, btop, and rclone without settings of their own.

## How to get to it (user POV)

- SUPER+SHIFT+F opens Firefox (see `desktop-hyprland.md`). The search bar and toolbar match the profile.
- Run `code` or `mpv <file>`.
- Open LearnHarness from the launcher, or run `learnharness`.
- Take a screenshot with SUPER+SHIFT+A, then press SUPER+SHIFT+I within 20 seconds to send it to the iPad.

## Driving it with verify

Preconditions: `$V build` after the edit.

- **Firefox profile.** Run `$V ls .config/mozilla`, then `$V diff-live .config/mozilla/firefox/moka/user.js` and `$V diff-live .config/mozilla/firefox/profiles.ini`. A pref edit shows as a `user_pref` hunk.
- **Firefox search.** `search.json.mozlz4` is compressed, so prove a search edit with `$V eval home-manager.users.moka.programs.firefox.profiles.moka.search.default` (or `.order`).
- **browserpass.** Run `$V ls .mozilla/native-messaging-hosts`.
- **Mime defaults.** Run `$V diff-live .config/mimeapps.list`. To see how the build resolves, copy the built file into a scratch dir `D` and run `XDG_CONFIG_HOME=$D xdg-mime query default x-scheme-handler/https`, which gives `firefox.desktop`.
- **mpv.** Run `$V diff-live .config/mpv/mpv.conf`.
- **VS Code.** Run `$V eval home-manager.users.moka.programs.vscode.mutableExtensionsDir`, which gives `true`.
- **LearnHarness.** With `B="$(cat $($V run)/toplevel.path)/etc/profiles/per-user/moka"`, run `grep ^Exec $B/share/applications/learnharness.desktop`, which gives `Exec=learnharness --no-sandbox %U`. A version bump shows in `$($V run)/closure-diff.txt`.
- **ShotDrop.** Run `$V diff-live .config/shotdrop/config.toml`, `$V file .config/systemd/user/shotdrop.service | grep ExecStart` (ends in `shotdrop daemon`), and `$V file .config/hypr/hyprland.lua | grep 'shotdrop trigger'` (one line).
- **Plain packages.** With the same `B`, run `command ls $B/bin | grep -xE 'anki|obsidian|zathura|sioyek|protonvpn-app|btop|rclone'`, which lists all seven.

## Gotchas

- Every default belongs in `firefox.nix`: a type with no entry falls to whichever app registered last, which for `http` and `https` is the Brave flatpak. An app that runs `xdg-mime default` (Claude Code does, for `claude-cli`) replaces the link with a plain file; `force = true` lets the next switch put the link back instead of failing, and the change is lost unless it's added to `firefox.nix`.
- Never run `shotdrop trigger` as a test: it sends a real screenshot to the iPad. The firewall has no port open for it, because the laptop only sends.
- To bump LearnHarness, change `version`, set `hash = ""`, build, and paste the hash from the error. The build fetches from GitHub.
- `$V diff-live .mozilla/firefox/...` fails with "No such file": the profile is under `.config/mozilla`. Only the browserpass host stays in `~/.mozilla`.
