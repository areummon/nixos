{pkgs, ...}: let
  # A marker file per working Claude Code session, holding the claude PID.
  # A session counts as working while its marker exists and that PID is alive,
  # so a crash or a missed hook can't keep the laptop awake.
  agentBusy = pkgs.writeShellApplication {
    name = "agent-busy";
    runtimeInputs = with pkgs; [coreutils jq procps];
    text = ''
      dir="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/agent-busy"

      is_agent() {
        case "$(cat "/proc/$1/comm" 2>/dev/null)" in
          claude | .claude-wrapped) return 0 ;;
          *) return 1 ;;
        esac
      }

      case "''${1:-}" in
        start | stop)
          # Hook side: never fail and never print, since UserPromptSubmit
          # output is added to the prompt and exit code 2 blocks it
          input=$(cat) || exit 0
          sid=$(jq -r '.session_id // empty' <<<"$input" 2>/dev/null) || exit 0
          [ -n "$sid" ] || exit 0
          mkdir -p "$dir"
          if [ "$1" = start ]; then
            pid=$PPID
            while [ "''${pid:-1}" -gt 1 ]; do
              if is_agent "$pid"; then
                echo "$pid" >"$dir/$sid"
                exit 0
              fi
              pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ') || exit 0
            done
          else
            # Background tasks keep running between turns
            tasks=$(jq '(.background_tasks // []) | length' <<<"$input" 2>/dev/null || echo 0)
            [ "$tasks" -gt 0 ] 2>/dev/null && exit 0
            rm -f "$dir/$sid"
          fi
          exit 0
          ;;
        check)
          # Exit 0 when some agent is working; drop markers of dead sessions
          busy=1
          for f in "$dir"/*; do
            [ -e "$f" ] || continue
            pid=$(cat "$f" 2>/dev/null || true)
            if [ -n "$pid" ] && is_agent "$pid"; then
              busy=0
            else
              rm -f "$f"
            fi
          done
          exit "$busy"
          ;;
        *)
          echo "usage: agent-busy start|stop|check" >&2
          exit 64
          ;;
      esac
    '';
  };

  hook = action: [
    {
      hooks = [
        {
          type = "command";
          command = "${agentBusy}/bin/agent-busy ${action}";
        }
      ];
    }
  ];
in {
  environment.systemPackages = [agentBusy];

  # Managed settings merge with ~/.claude/settings.json hooks, so the user file
  # stays hand-edited. 2.1.330 has no Interrupt event; an interrupted turn
  # clears through the idle_prompt notification instead.
  environment.etc."claude-code/managed-settings.d/50-agent-busy.json".text = builtins.toJSON {
    hooks = {
      UserPromptSubmit = hook "start";
      Stop = hook "stop";
      StopFailure = hook "stop";
      SessionEnd = hook "stop";
      Notification = [
        {
          matcher = "idle_prompt";
          inherit (builtins.head (hook "stop")) hooks;
        }
      ];
    };
  };

  # Started by hypridle's last idle step: suspend once no agent is working,
  # unless the battery runs low first. hypridle stops it on activity.
  systemd.user.services.idle-suspend = {
    description = "Suspend when idle and no coding agent is working";
    path = [agentBusy pkgs.systemd pkgs.coreutils];
    script = ''
      low_battery() {
        [ "$(cat /sys/class/power_supply/AC/online 2>/dev/null || echo 1)" = 0 ] &&
          [ "$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null || echo 100)" -le 15 ]
      }
      while agent-busy check && ! low_battery; do
        sleep 60
      done
      exec systemctl suspend-then-hibernate
    '';
  };
}
