{
  pkgs,
  lib,
  config,
  ...
}: let
  # nixpkgs Chromium for Hermes's browser_exec and the agent-browser CLI; both
  # would otherwise download a build that fails on NixOS.
  chromiumPath = "${pkgs.chromium}/bin/chromium";

  # Hermes comes prebuilt from llm-agents (cache.numtide.com); the hermes-agent
  # flake input only supplies the home-manager module. That module expects two
  # things of its own package that the llm-agents one lacks, bridged here.
  hermes = pkgs.llm-agents.hermes-agent;

  # 1. `hermesVenv`: a python3 that imports hermes_cli, used to stamp
  # config.yaml. The hermes wrapper exports the interpreter and source root.
  hermesVenv = pkgs.runCommand "hermes-venv" {} ''
    mkdir -p $out/bin
    eval "$(grep -E "^export HERMES_PYTHON(_SRC_ROOT)?=" ${hermes}/bin/hermes)"
    test -x "$HERMES_PYTHON" && test -d "$HERMES_PYTHON_SRC_ROOT"
    {
      echo "#!${pkgs.runtimeShell}"
      echo "PYTHONPATH=$HERMES_PYTHON_SRC_ROOT exec $HERMES_PYTHON \"\$@\""
    } > $out/bin/python3
    chmod +x $out/bin/python3
  '';
  # The llm-agents wrapper throws on overrideAttrs, so attach it directly
  hermesPackage = hermes // {inherit hermesVenv;};

  # 2. A desktop package that takes the launcher environment (HERMES_HOME of
  # the service) through `.override {extraEnv, extraRun}`.
  hermesDesktop = lib.makeOverridable (
    {
      extraEnv ? {},
      extraRun ? [],
    }:
      pkgs.symlinkJoin {
        inherit (pkgs.llm-agents.hermes-desktop) pname version;
        paths = [pkgs.llm-agents.hermes-desktop];
        nativeBuildInputs = [pkgs.makeWrapper];
        postBuild = ''
          wrapProgram $out/bin/hermes-desktop ${lib.escapeShellArgs (
            lib.concatLists (lib.mapAttrsToList (name: value: ["--set" name value]) extraEnv)
            ++ lib.concatMap (line: ["--run" line]) extraRun
          )}
        '';
      }
  ) {};
in {
  programs.hermes-agent = {
    enable = true;
    # Electron app; runs this same Hermes build against the service's HERMES_HOME.
    desktop = {
      enable = true;
      package = hermesDesktop;
    };
  };

  # The agent-browser CLI; Hermes itself reads browser.executable_path below.
  home.packages = [pkgs.agent-browser pkgs.chromium];
  home.sessionVariables.AGENT_BROWSER_EXECUTABLE_PATH = chromiumPath;

  services.hermes-agent = {
    enable = true;
    package = hermesPackage;
    environmentFiles = [
      "${config.home.homeDirectory}/.secrets/openrouter.env"
    ];
    settings = {
      model.default = "claude-opus-5-5";
      model.provider = "anthropic";
      # One chat that never ends (hermes-plugins/optmem), next to the built-in MEMORY.md / USER.md.
      memory.provider = "optmem";
      memory.optmem.compactor_model = "claude-haiku-5-5";
      # The view (up to 128 KB) arrives as the memory prefetch. Hermes swaps a prefetch
      # over 10x this cap for a 1 KB preview; optmem warns below 160,000.
      hooks.output_spill.max_chars = 200000;
      terminal.backend = "local";
      # Nous Portal tools; "" = inherit web.backend ("nous" there fails).
      web = {
        backend = "nous";
        search_backend = "";
        extract_backend = "";
      };
      image_gen.provider = "nous";
      tts.provider = "nous";
      # A local Chromium instead of paid Browser Use cloud. Hermes finds it only through
      # executable_path: lazy installs are off, and it ignores AGENT_BROWSER_*.
      browser.cloud_provider = "local";
      browser.executable_path = chromiumPath;
      approvals = {
        mode = "smart";
        cron_mode = "deny";
        single_query_mode = "deny";
        unattended_mode = "deny";
      };
      security = {
        redact_secrets = true;
        tirith_enabled = true;
        # Nix supplies the runtime tools. A lazy download lands generic-linux binaries
        # NixOS can't exec, and its ~/.hermes/tools/facts.json makes the startup check
        # demand pm copies of node/npm/ffmpeg/ripgrep ("install out of sync").
        allow_lazy_installs = false;
      };
      privacy.redact_pii = true;
      fallback_providers = [
        {
          provider = "anthropic";
          model = "claude-sonnet-5-5";
        }
      ];
    };
  };

  # Not services.hermes-agent.extraPlugins: it links plugins as nix-managed-<name>, and a
  # memory provider's directory name is its memory.provider name.
  home.file."${config.services.hermes-agent.hermesHome}/plugins/optmem".source = ./hermes-plugins/optmem;
}
