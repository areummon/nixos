{pkgs, ...}: {
  programs.opencode = {
    enable = true;
    package = pkgs.llm-agents.opencode;
    settings = {
      model = "opencode/deepseek-v4.1-flash-free";
      small_model = "opencode/deepseek-v4.1-flash-free";
    };
  };
}
