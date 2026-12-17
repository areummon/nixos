{
  inputs,
  pkgs,
  lib,
  config,
  ...
}: {
  wayland.windowManager.hyprland = {
    enable = true;
    systemd.enable = false;
    # Same builds as programs.hyprland in the NixOS config; Home Manager's
    # module would otherwise default to nixpkgs' Hyprland
    package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
    portalPackage = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland;
    xwayland.enable = true;
    settings = {};
    configType = "lua";
    extraConfig = ''
      ------------------
      ---- MONITORS ----
      ------------------

      hl.monitor({
          output = "eDP-1",
          mode = "1920x1200@60",
          position = "0x0",
          scale = 1,
      })


      -------------------
      ---- AUTOSTART ----
      -------------------

      -- Nothing to exec here: waybar, swaync, cliphist and the polkit agent
      -- run as systemd user services, and fcitx5 is started by its XDG
      -- autostart entry through uwsm.


      -------------------------------
      ---- ENVIRONMENT VARIABLES ----
      -------------------------------

      -- Cursor and other session variables come from home.sessionVariables /
      -- gtk.cursorTheme (see home-manager/home.nix and theme/theme.nix).


      -----------------------
      ---- LOOK AND FEEL ----
      -----------------------

      hl.config({
          general = {
              gaps_in = 5,
              gaps_out = 10,
              border_size = 2,

              col = {
                  -- Dark borders; the focused window gets a faint lighter edge
                  active_border = {
                      colors = {
                          "rgba(3a3a3acc)",
                          "rgba(121212aa)",
                      },
                      angle = 45,
                  },

                  inactive_border = "rgba(121212aa)",
              },

              resize_on_border = true,
              allow_tearing = false,
              layout = "dwindle",
          },

          decoration = {
              rounding = 12,
              rounding_power = 2.5, -- slightly smoother than a circular corner

              active_opacity = 1.0, -- focused window stays crisp; unfocused stay glassy
              inactive_opacity = 0.80,

              -- Soft shadow, lighter on unfocused windows, dropped a few px
              shadow = {
                  enabled = true,
                  range = 20,
                  render_power = 3, -- valid range is 1-4
                  offset = { 0, 3 },
                  color = "rgba(00000066)",
                  color_inactive = "rgba(00000040)",
              },

              -- A light blur with a touch of noise reads as
              -- smooth frosted glass instead of a grainy smear
              blur = {
                  enabled = true,
                  size = 3,
                  passes = 2,
                  noise = 0.01,
                  contrast = 0.95,
                  brightness = 0.8, -- darken the backdrop slightly: smoked glass, crisper text
                  vibrancy = 0.1696,
                  popups = true,
                  new_optimizations = true,
                  xray = true, -- blur only the wallpaper, not windows stacked behind
                  ignore_opacity = true,
              },
          },

          animations = {
              enabled = true,
          },

          dwindle = {
              preserve_split = true,
          },

          master = {
              new_status = "master",
          },

          input = {
              kb_layout = "us",
              follow_mouse = 1,
              sensitivity = 0,

              touchpad = {
                  natural_scroll = true,
              },
          },

          misc = {
              disable_hyprland_logo = true,
              disable_splash_rendering = false,
              mouse_move_enables_dpms = false,
          },
      })

      -----------------------
      ---- ANIMATIONS -------
      -----------------------

      hl.curve("easeOutQuint", {
          type = "bezier",
          points = {
              { 0.23, 1 },
              { 0.32, 1 },
          },
      })

      hl.curve("easeInOutCubic", {
          type = "bezier",
          points = {
              { 0.65, 0.05 },
              { 0.36, 1 },
          },
      })

      hl.curve("linear", {
          type = "bezier",
          points = {
              { 0, 0 },
              { 1, 1 },
          },
      })

      hl.curve("almostLinear", {
          type = "bezier",
          points = {
              { 0.5, 0.5 },
              { 0.75, 1 },
          },
      })

      hl.curve("quick", {
          type = "bezier",
          points = {
              { 0.15, 0 },
              { 0.1, 1 },
          },
      })


      hl.animation({
          leaf = "global",
          enabled = true,
          speed = 10,
          bezier = "default",
      })

      hl.animation({
          leaf = "border",
          enabled = true,
          speed = 5.39,
          bezier = "easeOutQuint",
      })

      hl.animation({
          leaf = "windows",
          enabled = true,
          speed = 4.79,
          bezier = "easeOutQuint",
      })

      hl.animation({
          leaf = "windowsIn",
          enabled = true,
          speed = 4.1,
          bezier = "easeOutQuint",
          style = "popin 87%",
      })

      hl.animation({
          leaf = "windowsOut",
          enabled = true,
          speed = 1.49,
          bezier = "linear",
          style = "popin 87%",
      })

      hl.animation({
          leaf = "fadeIn",
          enabled = true,
          speed = 1.73,
          bezier = "almostLinear",
      })

      hl.animation({
          leaf = "fadeOut",
          enabled = true,
          speed = 1.46,
          bezier = "almostLinear",
      })

      hl.animation({
          leaf = "fade",
          enabled = true,
          speed = 3.03,
          bezier = "quick",
      })

      hl.animation({
          leaf = "layers",
          enabled = true,
          speed = 3.81,
          bezier = "easeOutQuint",
      })

      hl.animation({
          leaf = "layersIn",
          enabled = true,
          speed = 4,
          bezier = "easeOutQuint",
          style = "fade",
      })

      hl.animation({
          leaf = "layersOut",
          enabled = true,
          speed = 1.5,
          bezier = "linear",
          style = "fade",
      })

      hl.animation({
          leaf = "fadeLayersIn",
          enabled = true,
          speed = 1.79,
          bezier = "almostLinear",
      })

      hl.animation({
          leaf = "fadeLayersOut",
          enabled = true,
          speed = 1.39,
          bezier = "almostLinear",
      })

      hl.animation({
          leaf = "workspaces",
          enabled = true,
          speed = 1.94,
          bezier = "almostLinear",
          style = "fade",
      })

      hl.animation({
          leaf = "workspacesIn",
          enabled = true,
          speed = 1.21,
          bezier = "almostLinear",
          style = "fade",
      })

      hl.animation({
          leaf = "workspacesOut",
          enabled = true,
          speed = 1.94,
          bezier = "almostLinear",
          style = "fade",
      })


      ----------------
      ----  INPUT  ----
      ----------------

      hl.gesture({
          fingers = 3,
          direction = "horizontal",
          action = "workspace",
      })

      hl.gesture({
          fingers = 3,
          direction = "down",
          mods = "ALT",
          action = "close",
      })

      hl.gesture({
          fingers = 4,
          direction = "pinch",
          action = "fullscreen",
      })

      hl.device({
          name = "epic-mouse-v1",
          sensitivity = 0.5,
      })


      ---------------------
      ---- KEYBINDINGS ----
      ---------------------

      local mainMod = "SUPER"


      -- Screenshot
      hl.bind(
          mainMod .. " + SHIFT + A",
          hl.dsp.exec_cmd("hyprshot -m region")
      )


      -- Send armed screenshot to iPad (ShotDrop)
      hl.bind(
          mainMod .. " + SHIFT + I",
          hl.dsp.exec_cmd("shotdrop trigger")
      )


      -- Terminal
      hl.bind(
          mainMod .. " + Q",
          hl.dsp.exec_cmd("kitty")
      )


      -- Close active window
      hl.bind(
          mainMod .. " + C",
          hl.dsp.window.close()
      )


      -- Exit Hyprland
      hl.bind(
          mainMod .. " + M",
          hl.dsp.exec_cmd("uwsm stop")
      )


      -- Toggle floating
      hl.bind(
          mainMod .. " + V",
          hl.dsp.window.float({
              action = "toggle",
          })
      )


      -- Application launcher
      hl.bind(
          mainMod .. " + R",
          hl.dsp.exec_cmd("wofi")
      )


      -- Pseudo tile
      hl.bind(
          mainMod .. " + P",
          hl.dsp.window.pseudo()
      )


      -- Toggle split
      hl.bind(
          mainMod .. " + J",
          hl.dsp.layout("togglesplit")
      )


      -- Firefox
      hl.bind(
          mainMod .. " + SHIFT + F",
          hl.dsp.exec_cmd("firefox")
      )


      -- Brave
      hl.bind(
          mainMod .. " + SHIFT + D",
          hl.dsp.exec_cmd("com.brave.Browser")
      )


      -- Lock screen
      hl.bind(
          mainMod .. " + L",
          hl.dsp.exec_cmd("loginctl lock-session")
      )


      -- Fullscreen
      hl.bind(
          mainMod .. " + F",
          hl.dsp.window.fullscreen({
              action = "toggle",
          })
      )


      -- Notification center
      hl.bind(
          mainMod .. " + N",
          hl.dsp.exec_cmd("swaync-client -t -sw")
      )


      -- Clipboard history
      hl.bind(
          mainMod .. " + SHIFT + V",
          hl.dsp.exec_cmd("cliphist list | wofi --dmenu --prompt Clipboard | cliphist decode | wl-copy")
      )


      ---------------------
      ---- WORKSPACES ----
      ---------------------

      -- Switch to workspace
      for i = 1, 10 do
          local key = i % 10

          hl.bind(
              mainMod .. " + " .. key,
              hl.dsp.focus({
                  workspace = i,
              })
          )

          -- Move active window to workspace
          hl.bind(
              mainMod .. " + SHIFT + " .. key,
              hl.dsp.window.move({
                  workspace = i,
              })
          )
      end


      -------------------------
      ---- ACTIVE WINDOW ------
      -------------------------

      hl.bind(
          mainMod .. " + SHIFT + L",
          hl.dsp.focus({
              direction = "right",
          })
      )

      hl.bind(
          mainMod .. " + SHIFT + H",
          hl.dsp.focus({
              direction = "left",
          })
      )

      hl.bind(
          mainMod .. " + SHIFT + J",
          hl.dsp.focus({
              direction = "down",
          })
      )

      hl.bind(
          mainMod .. " + SHIFT + K",
          hl.dsp.focus({
              direction = "up",
          })
      )


      -- Move active window
      for key, direction in pairs({ H = "left", J = "down", K = "up", L = "right" }) do
          hl.bind(
              mainMod .. " + CTRL + " .. key,
              hl.dsp.window.move({
                  direction = direction,
              })
          )
      end


      -----------------------
      ---- SCRATCHPAD -------
      -----------------------

      hl.bind(
          mainMod .. " + S",
          hl.dsp.workspace.toggle_special("magic")
      )

      hl.bind(
          mainMod .. " + SHIFT + S",
          hl.dsp.window.move({
              workspace = "special:magic",
          })
      )

      -- Proton VPN scratchpad: hide/show without terminating the app
      hl.bind(
          mainMod .. " + O",
          hl.dsp.workspace.toggle_special("protonvpn")
      )

      hl.bind(
          mainMod .. " + SHIFT + O",
          hl.dsp.window.move({
              workspace = "special:protonvpn",
          })
      )


      -----------------------------
      ---- WORKSPACE SCROLL -------
      -----------------------------

      hl.bind(
          mainMod .. " + mouse_down",
          hl.dsp.focus({
              workspace = "e+1",
          })
      )

      hl.bind(
          mainMod .. " + mouse_up",
          hl.dsp.focus({
              workspace = "e-1",
          })
      )


      -----------------------------
      ---- MOUSE WINDOW BINDS -----
      -----------------------------

      hl.bind(
          mainMod .. " + mouse:272",
          hl.dsp.window.drag(),
          {
              mouse = true,
          }
      )

      hl.bind(
          mainMod .. " + mouse:273",
          hl.dsp.window.resize(),
          {
              mouse = true,
          }
      )


      -------------------------------
      ---- MULTIMEDIA KEYBINDS ------
      -------------------------------

      -- Volume
      hl.bind(
          "XF86AudioRaiseVolume",
          hl.dsp.exec_cmd(
              "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"
          ),
          {
              locked = true,
              repeating = true,
          }
      )

      hl.bind(
          "XF86AudioLowerVolume",
          hl.dsp.exec_cmd(
              "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
          ),
          {
              locked = true,
              repeating = true,
          }
      )

      hl.bind(
          "XF86AudioMute",
          hl.dsp.exec_cmd(
              "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
          ),
          {
              locked = true,
          }
      )

      hl.bind(
          "XF86AudioMicMute",
          hl.dsp.exec_cmd(
              "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"
          ),
          {
              locked = true,
          }
      )


      -- Brightness
      hl.bind(
          "XF86MonBrightnessUp",
          hl.dsp.exec_cmd(
              "brightnessctl s 10%+"
          ),
          {
              locked = true,
              repeating = true,
          }
      )

      hl.bind(
          "XF86MonBrightnessDown",
          hl.dsp.exec_cmd(
              "brightnessctl s 10%-"
          ),
          {
              locked = true,
              repeating = true,
          }
      )


      -- Media
      hl.bind(
          "XF86AudioNext",
          hl.dsp.exec_cmd("playerctl next"),
          {
              locked = true,
          }
      )

      hl.bind(
          "XF86AudioPause",
          hl.dsp.exec_cmd("playerctl play-pause"),
          {
              locked = true,
          }
      )

      hl.bind(
          "XF86AudioPlay",
          hl.dsp.exec_cmd("playerctl play-pause"),
          {
              locked = true,
          }
      )

      hl.bind(
          "XF86AudioPrev",
          hl.dsp.exec_cmd("playerctl previous"),
          {
              locked = true,
          }
      )


      --------------------------------
      ---- WINDOWS AND WORKSPACES ----
      --------------------------------


      -- Browsers: always opaque
      hl.window_rule({
          name = "opaque-browsers",
          match = {
              class = "^(firefox|librewolf|brave-browser)$",
          },
          opaque = true,
      })

      -- Ignore maximize requests
      hl.window_rule({
          name = "suppress-maximize",
          match = {
              class = ".*",
          },
          suppress_event = "maximize",
      })


      -- Fix some dragging issues with XWayland
      hl.window_rule({
          name = "fix-xwayland-drags",
          match = {
              class = "^$",
              title = "^$",
              xwayland = true,
              float = true,
              fullscreen = false,
              pin = false,
          },
          no_focus = true,
      })


      -- Remove maximum-size restrictions
      hl.window_rule({
          name = "remove-max-size",
          match = {
              class = ".*",
          },
          no_max_size = true,
      })


      --------------------
      ---- LAYER RULES ---
      --------------------

      -- Wofi
      hl.layer_rule({
          match = {
              namespace = "wofi",
          },
          blur = true,
          ignore_alpha = 0.4,
      })


      -- Waybar
      hl.layer_rule({
          match = {
              namespace = "waybar",
          },
          blur = true,
          ignore_alpha = 0,
      })


      -- Swaync: notification popups and control center
      hl.layer_rule({
          match = {
              namespace = "^swaync-(notification-window|control-center)$",
          },
          blur = true,
          ignore_alpha = 0.3, -- blur only the card, not faint pixels around its corners
      })
    '';
  };
}
