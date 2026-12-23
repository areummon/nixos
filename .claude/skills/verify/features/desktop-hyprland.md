# Hyprland desktop

A Hyprland session (Lua config, started by uwsm from the first TTY login) with waybar, a wofi launcher and clipboard picker, swaync notifications, idle dimming, locking and suspend, a wallpaper, night-light, and a polkit agent. The session daemons are user units on `graphical-session.target`, not `exec-once`.

Owners: `desktop/apps/hyprland/hyprland.nix` (monitors, binds, rules, all in one `extraConfig` Lua string), `hypridle.nix`, `hyprlock.nix`, `hyprpaper.nix`, `hyprsunset.nix`, `session.nix` (polkit, cliphist, swaync and its CSS), `desktop/apps/waybar/`, `desktop/apps/wofi/wofi.nix`, `desktop/theme/theme.nix`, the idle suspend service in `nixos/agent-awake.nix`, portals in `home-manager/home.nix`. System side: `programs.hyprland` with `withUWSM` in `nixos/configuration.nix`.

## Sub-features

- `hypr-binds`: SUPER+Q kitty, +C close, +R wofi, +SHIFT+F firefox, +SHIFT+D Brave (`com.brave.Browser`, a flatpak installed outside the flake), +L lock, +N notification center, +SHIFT+V clipboard, +SHIFT+A region screenshot, +SHIFT+I send it to the iPad (ShotDrop, see desktop-apps.md), +M `uwsm stop`, +S/+O special workspaces `magic`/`protonvpn` (+SHIFT+S/+SHIFT+O move the window there), plus media and brightness keys. Also: +V float, +P pseudo, +J split, +F fullscreen, +1..0 / +SHIFT+1..0 workspaces, +SHIFT+H/J/K/L focus (so +SHIFT+L is focus-right, not lock), +CTRL+H/J/K/L move window, SUPER+scroll cycles workspaces, LMB drag / RMB resize. Gestures: 3-finger swipe switches workspace, ALT+3-finger down closes, 4-finger pinch toggles fullscreen.
- `hypr-idle`: dims at 150s, locks at 300s, DPMS off at 330s, and locks before sleep (`hypridle.nix`). At 1800s it starts the `idle-suspend` user service, which waits for working Claude Code sessions before suspending (`agent-awake` in system.md); activity stops it. hyprsunset steps through six profiles from 07:00 to 21:00 (`hyprsunset.nix`).
- `hypr-lock`: hyprlock look plus a PAM entry (`security.pam.services.hyprlock`). SUPER+L runs `loginctl lock-session`, and hypridle's `lock_cmd` (`pidof hyprlock || hyprlock`) starts hyprlock, so locking needs `hypridle.service` running.
- `waybar`: left (`custom/user`, which is the notifications button that runs `swaync-client`, then workspaces and window), center (language, temp, mem, cpu, distro, idle inhibitor, time, date, network, bluetooth), right (mpris, audio, backlight, battery, power). The `network`, `bluetooth`, `backlight`, `volume`, and `power` handlers are in `waybar/scripts/*`: click for network, bluetooth, and power (right-click on network or bluetooth runs the script with `off`, which turns that radio off), click (mute) and scroll for volume, scroll only for backlight. `power` opens an fzf menu in kitty (lock, shutdown, reboot, logout, hibernate, suspend). Right-click on `custom/user` toggles do-not-disturb, and battery warning/critical/full events call `notify-send`.
- `session-daemons`: `hyprpolkitagent`, `cliphist`, `cliphist-images`, `swaync`, `waybar`, `hypridle`, `hyprpaper`, `hyprsunset`, `shotdrop` units.
- `theme`: GTK dark, Papirus, McMojave hyprcursor (installed by hand in `~/.local/share/icons`).

## How to get to it (user POV)

- Log in on TTY1. zsh `profileExtra` runs `uwsm start default` (through `systemd-cat -t uwsm_start`) when `uwsm check may-start && uwsm select` succeeds. `uwsm select` shows a compositor menu; cancelling it leaves you in the shell.
- Press the binds above, click waybar modules, or wait for the idle timeouts.

## Driving it with verify

Preconditions: `$V build` after the edit.

- **Config parses.** Run `$V hypr-check`. It prints `config ok` and exits 0. A Lua error prints the line and exits 1.
- **Bind changed.** Run `$V diff-live .config/hypr/hyprland.lua`. The patch shows only the intended `hl.bind(...)` hunk.
- **Idle/lock/wallpaper.** Run `$V diff-live .config/hypr/hypridle.conf`. Use the same for `hyprlock.conf`, `hyprpaper.conf`, and `hyprsunset.conf`.
- **Waybar.** Run `$V diff-live .config/waybar/config` and `.config/waybar/style.css`. Scripts are under `.config/waybar/scripts/`.
- **Session units.** Run `$V file .config/systemd/user/swaync.service`. Then `$V ls .config/systemd/user/graphical-session.target.wants` lists each daemon.
- **Theme and lock PAM.** Run `$V eval home-manager.users.moka.dconf.settings 's: s."org/gnome/desktop/interface"'` and `$V eval security.pam.services 'p: p ? hyprlock'` (`true`).
- **wofi.** Run `$V diff-live .config/wofi/config` and `.config/wofi/style.css`.
- **Portals.** Run `$V file .config/xdg-desktop-portal/hyprland-portals.conf`, which gives `default=hyprland;gtk`.
- **Notification CSS.** Run `$V diff-live .config/swaync/style.css`.
- **Runtime (post-switch).** Run `hyprctl reload` or log in again, then `hyprctl binds` and `systemctl --user status waybar`. The user does this after switching.

## Gotchas

- Hyprland 0.57's `--verify-config` occasionally segfaults (exit 139, "dumped core") on a valid config; it did once in 8 runs. Rerun `hypr-check` before blaming the config. Exit 1 with a Lua error is the real failure.
- Binds live inside a single Lua heredoc in `hyprland.nix`. Nix doesn't parse it, so a Lua error only shows in `hypr-check`.
- `wayland.windowManager.hyprland.systemd.enable = false`: uwsm owns the session. Don't add `exec-once` for daemons; add a home-manager service instead.
- Image paths are `~/Pictures/wallpapers/greenleaves2.jpg` (hyprpaper), plus `~/Pictures/wallpapers/lockwallpaper1.jpg` and `~/Pictures/icons/icon2.1.jpg` (hyprlock). That folder is personal, so don't open it without asking. A missing file builds fine.
- Blur for `waybar`, `wofi`, and the swaync glass comes from three Hyprland `layer_rule`s near the end of `hyprland.lua`.
