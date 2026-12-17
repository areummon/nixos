{pkgs, ...}: let
  mkAgentLayout = agent: ''
    layout {
      default_tab_template {
        pane size=1 borderless=true {
          plugin location="zellij:tab-bar"
        }
        children
        pane size=2 borderless=true {
          plugin location="zellij:status-bar"
        }
      }
      tab name="${agent}" focus=true {
        pane split_direction="vertical" {
          pane size="55%" command="${agent}" focus=true
          pane size="45%" split_direction="horizontal" {
            pane size="50%" command="lazygit"
            pane size="50%" command="hunk" {
              args "diff" "--watch" "--transparent-bg"
            }
          }
        }
      }
    }
  '';
in {
  programs.zellij = {
    enable = true;
    package = pkgs.zellij;
    settings = {
      theme = "everforest-dark-hard";
      copy_on_select = true;
    };
    themes.everforest-dark-hard = ''
      themes {
        everforest-dark-hard {
          fg "#d3c6aa"
          bg "#2e383c"
          black "#1e2326"
          red "#e67e80"
          green "#a7c080"
          yellow "#dbbc7f"
          blue "#7fbbb3"
          magenta "#d699b6"
          cyan "#83c092"
          white "#d3c6aa"
          orange "#e69875"
        }
      }
    '';
    layouts = {
      claude = mkAgentLayout "claude";
      agy = mkAgentLayout "agy";
    };
  };
}
