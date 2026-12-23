# System

The NixOS layer: systemd-boot with LUKS, flakes with binary caches and `nh` cleanup, NetworkManager (with OpenVPN), bluetooth, PipeWire (quantum 1024, min 512), fcitx5 (Mozc, Hangul), caps-to-escape/ctrl, flatpak, podman (docker-compatible), gnome-keyring, zram, and suspend-then-hibernate. Home-manager runs as a NixOS module from here.

Owner: `nixos/configuration.nix`. Hardware and disks: `nixos/hardware-configuration.nix` (generated, plus `allowDiscards`), with the nixos-hardware `lenovo-thinkpad-p14s-amd-gen5` profile. Agent-aware idle suspend: `nixos/agent-awake.nix`. Overlays: `overlays/default.nix`. Inputs and pins: `flake.nix`, `flake.lock`.

## Sub-features

- `nix-settings`: substituters, `nix.optimise` weekly (not `auto-optimise-store`), `programs.nh` with `nh clean all --keep 5 --keep-since 7d` weekly in place of `nix.gc`, channels off.
- `boot`: systemd-boot, keeps 5 generations (the 512M ESP holds one kernel+initrd per latest-kernel generation), `linuxPackages_latest`, both LUKS devices in `hardware-configuration.nix` with `allowDiscards`. nixos-hardware's amdgpu-in-initrd and 32-bit graphics are turned off in `configuration.nix`.
- `power`: `boot.resumeDevice` on the swap LUKS mapping, `HibernateDelaySec=90min`, lid on battery does suspend-then-hibernate, lid on AC plain suspend. zram at 100% with `vm.swappiness=180`, oomd on user slices.
- `agent-awake`: Claude Code hooks from `/etc/claude-code/managed-settings.d/50-agent-busy.json` keep a marker per working session in `$XDG_RUNTIME_DIR/agent-busy/` (`agent-busy start|stop|check`). hypridle's 30-minute step starts the `idle-suspend` user service, which waits while `agent-busy check` succeeds (unless on battery at 15% or less), then runs `systemctl suspend-then-hibernate`. Dim, lock, and screen-off are unchanged, and the lid ignores it.
- `network`: NetworkManager with nameservers 1.1.1.1/8.8.8.8 and the openvpn plugin. The firewall is on (NixOS default) with no port open globally; the podman module opens DNS (53 TCP and UDP) on `podman+` interfaces only. Bluetooth is on at boot.
- `audio`: PipeWire with alsa/pulse, default quantum 1024, min 512, max 2048. `configure-sound-leds` turns off the mic LED when the sysfs path is writable.
- `input`: fcitx5 for Wayland (Mozc, Hangul, GTK addon), `us` X11 layout, interception-tools caps2esc (`caps2esc -m 0`).
- `virt`: podman (`dockerCompat`), distrobox.
- `desktop-services`: gvfs, power-profiles-daemon, upower, gnome-keyring with PAM, fwupd, flatpak, fstrim, zram ahead of the disk swap device from `hardware-configuration.nix`.
- `session`: the Hyprland NixOS module with the pinned package and portal, `withUWSM`, zsh as the login shell, and `linger = false` for moka, so user units run only while logged in.
- `inputs`: nixpkgs (nixos-unstable), nixpkgs-stable (26.05), home-manager master, hyprland, nixos-hardware, shotdrop (home-manager module), llm-agents (numtide/llm-agents.nix, no `follows`, served by cache.numtide.com), hermes-agent (module only; the Hermes packages come from `pkgs.llm-agents`).

## How to get to it (user POV)

- Everything takes effect after `sudo nixos-rebuild switch --flake .#nixos`, or the `update` alias (`nh os switch`). Boot and kernel changes need a reboot.

## Driving it with verify

Preconditions: `$V build` after the edit.

- **Registry.** Run `$V eval nix.registry builtins.attrNames`, which gives `["nixpkgs"]`.
- **Option value.** Run `$V eval services.pipewire.extraConfig.pipewire`, or any other option path such as `networking.networkmanager.insertNameservers`. The JSON holds the new value.
- **System package added.** Run `$V build`. The `status:` closure diff lists the package with `∅ → <version>`.
- **Input bump.** After `nix flake update <input>`, run `$V build`. The closure diff shows the version changes. Run `$V hypr-check` too when `hyprland` moved.
- **Firewall.** Run `$V eval networking.firewall 'f: { inherit (f) enable allowedTCPPorts allowedUDPPorts interfaces; }'`.
- **Systemd system unit.** Run `cat "$(cat $($V run)/toplevel.path)/etc/systemd/system/configure-sound-leds.service"`. Its `ExecStart` only names a store path; `$V eval systemd.services.configure-sound-leds.script` shows what it does.
- **Boot and power.** With `T=$(cat $($V run)/toplevel.path)`, run `$V eval boot 'b: { gens = b.loader.systemd-boot.configurationLimit; discard = builtins.mapAttrs (_: d: d.allowDiscards) b.initrd.luks.devices; }'` (5, and `true` for both devices), `cat $T/etc/systemd/{sleep,logind,zram-generator}.conf`, and `grep -o 'resume=[^" ]*' $T/boot.json` (the swap LUKS mapping).
- **Cleanup.** Run `$V eval programs.nh.clean` and `$V eval nix.gc.automatic` (`false`).
- **Agent-awake.** Test the built script on a scratch runtime dir, from inside Claude Code (`start` looks for a `claude` ancestor): `export D=$(mktemp -d); ab() { XDG_RUNTIME_DIR=$D $T/sw/bin/agent-busy "$@"; }`. `ab check` exits 1, then 0 after `echo '{"session_id":"t"}' | ab start`, and 1 again after the same input to `ab stop`. Read the suspend loop with `$V eval systemd.user.services.idle-suspend.script`; it's a NixOS unit, so `$V file` doesn't find it.
- **Input and virt.** Run `$V eval i18n.inputMethod 'i: map (p: p.name) i.fcitx5.addons'`, and `command ls $T/sw/bin | grep -xE 'podman|docker|distrobox'`, which lists all three.
- **Activation (post-switch).** Run `systemctl status <unit>` and `nixos-version`. The user does this after switching.

## Gotchas

- `hardware-configuration.nix` is machine-generated but carries a hand edit: `allowDiscards` on both LUKS devices. It also holds the swap LUKS device that `boot.resumeDevice` needs. After regenerating it, check that all of these are still there.
- Never start `idle-suspend` to test it: with no agent working it suspends the machine at once.
- `agent-busy` counts only Claude Code processes, so a working omp, Hermes, or OpenCode session doesn't hold off suspend. `stop` keeps the marker while the hook input lists background tasks.
- `system.stateVersion` and `home.stateVersion` are `24.11` on purpose. Never bump them as part of an upgrade.
- `flake-registry = ""` only turns off the global registry download. NixOS still pins `nixpkgs` in `/etc/nix/registry.json` to this system's nixos-unstable source, so `nixpkgs#foo` works and resolves to unstable. For the release, use `nix shell --inputs-from . nixpkgs-stable#foo`.
- `environment.pathsToLink` adds `/share/xdg-desktop-portal` and `/share/applications` (portal `.desktop` files). Both are required by the home-manager portal setup in `home.nix`. Removing either fails the build with a home-manager `xdg.portal` assertion.
- `$V eval services.pipewire.extraConfig` fails as a whole: nixpkgs made `extraConfig.client-rt` a removed option that throws when read. Evaluate the sub-key you edited (`.pipewire`, `.pipewire-pulse`, `.client`).
- `hermes-agent.url` follows upstream main and supplies only the home-manager module, so `nix flake update hermes-agent` moves the module while the Hermes version moves with `llm-agents`.
- `pkgs` is nixos-unstable, and `pkgs.stable` (26.05) comes from the overlay. Only fcitx5 (it breaks on unstable) and interception-tools are pinned to it. `fcitx5-with-addons` and `interception-tools` are swapped in the overlay because their modules take no package option, and the fcitx5 addons and the caps2esc plugin are named as `pkgs.stable.*` in `configuration.nix`. Mixing both sets for one package in one profile causes `buildEnv` conflicts.
