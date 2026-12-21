{
  config,
  lib,
  username,
  ...
}:
let
  inherit (lib) mkIf mkForce;
  cfg = config.programs.hyprland;
in
{
  config = mkIf cfg.enable {
    home-manager.users.${username} = {
      imports = [ ../home-manager/gui/hyprland.nix ];

      wayland.windowManager.hyprland.extraConfig = ''
        pcall(require, 'machines.' .. '${config.networking.hostName}')
      '';
    };

    environment = {
      # Allows lua stub file to be accessed from /run/current-system/sw/share/hypr
      pathsToLink = [ "/share/hypr" ];

      sessionVariables = {
        GDK_BACKEND = "wayland,x11,*";
        QT_QPA_PLATFORM = "wayland;xcb";
        QT_WAYLAND_DISABLE_WINDOWDECORATION = 1;
        QT_AUTO_SCREEN_SCALE_FACTOR = 1;
      };
    };

    programs = {
      hyprland.withUWSM = true;
      dux-shell.enable = true;
      dux-search.enable = true;
      dux-files.enable = true;
      dux-calendar.enable = true;
    };

    security.pam.services = {
      greetd.oo7 = { inherit (config.services.greetd) enable; };
    };

    services.displayManager = {
      autoLogin.user = username;
      defaultSession = mkForce "hyprland-uwsm";

      dux-greeter = {
        enable = true;
        compositor = {
          name = "hyprland";
          customConfig = # lua
            ''
              hl.env("DMS_RUN_GREETER", "1")

              hl.config({
                animations = {
                  enabled = false,
                },
                decoration = {
                  blur = {
                    enabled = false,
                  },
                  rounding = 0,
                  shadow = {
                    enabled = false,
                  },
                },
                ecosystem = {
                  no_update_news = true,
                },
                general = {
                  border_size = 0,
                  gaps_in = 0,
                  gaps_out = 0,
                },
                misc = {
                  disable_hyprland_logo = true,
                  disable_splash_rendering = true,
                  middle_click_paste = false,
                },
              })
            '';
        };
        configHome = "/home/${username}";
      };
    };
  };
}
