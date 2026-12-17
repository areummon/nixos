{
  pkgs,
  lib,
  config,
  ...
}: {
  services.hypridle = {
    enable = true;
    package = pkgs.hypridle;
    settings = {
      general = {
        lock_cmd = "pidof hyprlock || hyprlock";
        before_sleep_cmd = "loginctl lock-session";
        # hyprctl dispatch takes Lua under the Lua config; `dpms off` is a syntax error there
        after_sleep_cmd = "hyprctl dispatch 'hl.dsp.dpms({action = \"on\"})'";
      };
      listener = [
        {
          #2.5 mins
          timeout = 150;
          on-timeout = "brightnessctl -s set 10";
          on-resume = "brightnessctl -r";
        }
        {
          # 5 mins
          timeout = 300;
          on-timeout = "loginctl lock-session";
        }
        {
          # 5.5 mins
          timeout = 330;
          on-timeout = "hyprctl dispatch 'hl.dsp.dpms({action = \"off\"})'";
          on-resume = "hyprctl dispatch 'hl.dsp.dpms({action = \"on\"})'";
        }
        {
          # 30 mins; waits while a coding agent is working (nixos/agent-awake.nix)
          timeout = 1800;
          on-timeout = "systemctl --user start idle-suspend.service";
          on-resume = "systemctl --user stop idle-suspend.service";
        }
      ];
    };
  };
}
