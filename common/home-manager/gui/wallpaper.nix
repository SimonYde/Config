{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib)
    getExe
    mkEnableOption
    mkIf
    mkOption
    types
    ;

  cfg = config.services.wallpaper;

  random-wallpaper =
    pkgs.writers.writeNuBin "random-wallpaper" # nu
      ''
        const WALLPAPER_DIR = "${cfg.directory}"

        let current = (^${cfg.getCommand} | complete)
        if $current.exit_code != 0 {
            error make { msg: "Wallpaper backend is not running" }
        }

        cd $WALLPAPER_DIR

        let currentPath = ($current.stdout | str trim)
        let files = (glob **/*.{png,jpeg,jpg} | path expand)
        let candidates = ($files | where $it != $currentPath)
        let pool = if ($candidates | is-empty) { $files } else { $candidates }
        let new = ($pool | shuffle | first)

        if ($new | is-empty) {
            exit 0
        }

        let result = (^${cfg.setCommand} $new | complete)
        if $result.exit_code != 0 {
            error make { msg: ($result.stderr | str trim) }
        }
        if ($result.stdout | str trim | str starts-with "ERROR") {
            error make { msg: ($result.stdout | str trim) }
        }

        if "XDG_RUNTIME_DIR" in $env {
            ln --symbolic --force $new $"($env.XDG_RUNTIME_DIR)/current-wallpaper"
        }
      '';
in
{
  options.services.wallpaper = {
    enable = mkEnableOption "random wallpaper cycling for any wallpaper engine";
    getCommand = mkOption {
      type = types.str;
      description = "Command that receives the current wallpaper";
      example = "dux-shell ipc call wallpaper get";
    };
    setCommand = mkOption {
      type = types.str;
      description = "Command that updates the current wallpaper";
      example = "dux-shell ipc call wallpaper set";
    };
    systemd.target = mkOption {
      type = types.str;
      description = "The wallpaper service that random wallpaper should work with.";
      example = "dms.service";
    };
    directory = mkOption {
      type = types.str;
    };
  };

  config = mkIf cfg.enable {
    home.packages = [ random-wallpaper ];

    systemd.user = {
      timers.random-wallpaper = {
        Unit = {
          Description = "Cycle wallpaper at random";
          PartOf = [ cfg.systemd.target ];
        };

        Timer.OnUnitActiveSec = "15min";

        Install.WantedBy = [ cfg.systemd.target ];
      };

      services.random-wallpaper = {
        Unit = {
          Description = "Cycle wallpaper at random";
          After = [ cfg.systemd.target ];
          Requisite = [ cfg.systemd.target ];
        };

        Service = {
          Type = "oneshot";
          ExecStart = getExe random-wallpaper;
          IOSchedulingClass = "idle";
          Restart = "on-failure";
          RestartSec = "10";
        };

        Install.WantedBy = [ cfg.systemd.target ];
      };
    };
  };
}
