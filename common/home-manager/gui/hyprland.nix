{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib) getExe mkForce mkOrder;
  inherit (config.syde.gui) file-manager terminal browser;
in
{
  config = {
    home.packages = with pkgs; [
      wl-clipboard # clipboard manager
      hyprpicker # color picker
      hyprpwcenter # audio graph
    ];

    programs = {
      hyprshot.enable = true;
    };

    services = {
      hypridle.enable = true;
      wallpaper = {
        enable = true;
        getCommand = "${getExe pkgs.dux-shell} ipc call wallpaper get";
        setCommand = "${getExe pkgs.dux-shell} ipc call wallpaper set";
        systemd.target = "dms.service";
      };
    };

    xdg.configFile."hypr/.luarc.json".enable = mkForce false;

    wayland.windowManager.hyprland = {
      enable = true;
      systemd.enable = false;
      configType = "lua";

      settings = {
        config = {
          input = {
            kb_layout = config.home.keyboard.layout;
            kb_variant = config.home.keyboard.variant;
            kb_options = builtins.concatStringsSep "," config.home.keyboard.options;
          };
        };
      };

      # NOTE: Delegate other options to a normal Hyprland config.
      extraConfig = mkOrder 1000 ''
        _G.browser = '${getExe browser.package}'
        _G.file_manager = '${getExe file-manager.package}'
        _G.terminal = '${getExe terminal.package}'
        require('imports')
      '';
    };

    services.hypridle.settings = {
      general = {
        lock_cmd = "${getExe pkgs.dux-shell} ipc call lock lock";
        after_sleep_cmd = ''hyprctl dispatch "hl.dsp.dpms({ action = 'enable' })"'';
        before_sleep_cmd = "loginctl lock-session";
      };

      listener = [
        {
          timeout = 360;
          on-timeout = ''hyprctl dispatch "hl.dsp.dpms({ action = 'disable' })"'';
          on-resume = ''hyprctl dispatch "hl.dsp.dpms({ action = 'enable' })"'';
        }
      ];
    };
  };
}
