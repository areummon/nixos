{
  imports = [
    ./claude.nix
    # Unused for now; re-add to reinstall Codex and its opencode-delegation profile.
    # ./codex.nix
    ./opencode.nix
    ./pi.nix
    ./herdr.nix
    ./hermes-agent-local.nix
    ./agents-md.nix
  ];
}
