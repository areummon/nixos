{
  pkgs,
  lib,
  config,
  ...
}: let
  # Sandboxed opencode: bubblewrap with a private home and isolated IPC,
  # process, UTS, cgroup, capability, and device namespaces. The agent can
  # access only its own state/config directories and the current workspace.
  # Network remains available because OpenCode needs to call model APIs.
  #
  # Usage:  cd ~/some/project && opencode-sandboxed
  #
  # $PWD is bound over the tmpfs home, so starting in $HOME or above it would
  # mount the real home (~/.ssh, ~/.secrets) read-write: refuse.
  opencode-sandboxed = pkgs.writeShellScriptBin "opencode-sandboxed" ''
    here=$(pwd -P)
    home=$(cd "$HOME" && pwd -P)
    case "$home/" in
      "$here"/* | "''${here%/}/"*)
        echo "opencode-sandboxed: $here is your home or above it, which would expose the whole home; cd into a project first" >&2
        exit 1
        ;;
    esac
    exec ${pkgs.bubblewrap}/bin/bwrap \
      --die-with-parent \
      --new-session \
      --unshare-pid \
      --unshare-uts \
      --unshare-ipc \
      --unshare-cgroup-try \
      --cap-drop ALL \
      --clearenv \
      --ro-bind /nix/store /nix/store \
      --ro-bind /etc /etc \
      --dir /opt \
      --ro-bind /run/current-system/sw /opt/system-profile \
      --ro-bind /etc/profiles/per-user/${config.home.username} /opt/user-profile \
      --proc /proc \
      --dev /dev \
      --tmpfs /tmp \
      --tmpfs /run \
      --tmpfs "$HOME" \
      --dir "$HOME/.config" \
      --dir "$HOME/.local" \
      --dir "$HOME/.local/share" \
      --bind-try "$HOME/.config/opencode" "$HOME/.config/opencode" \
      --bind-try "$HOME/.local/share/opencode" "$HOME/.local/share/opencode" \
      --bind-try "$HOME/.cache/opencode" "$HOME/.cache/opencode" \
      --bind "$PWD" "$PWD" \
      --chdir "$PWD" \
      --setenv HOME "$HOME" \
      --setenv USER "${config.home.username}" \
      --setenv LOGNAME "${config.home.username}" \
      --setenv PATH "/opt/system-profile/bin:/opt/user-profile/bin:/run/wrappers/bin" \
      --setenv XDG_CONFIG_HOME "$HOME/.config" \
      --setenv XDG_DATA_HOME "$HOME/.local/share" \
      --setenv XDG_CACHE_HOME "$HOME/.cache" \
      ${pkgs.llm-agents.opencode}/bin/opencode "$@"
  '';
in {
  programs.opencode = {
    enable = true;
    package = pkgs.llm-agents.opencode;
    settings = {
      model = "opencode/deepseek-v4.1-flash-free";
      small_model = "opencode/deepseek-v4.1-flash-free";
    };
  };

  home.packages = [
    opencode-sandboxed
  ];
}
