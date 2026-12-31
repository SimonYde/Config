{
  config,
  lib,
  ...
}:
let
  inherit (config.syde) server;
  inherit (server) internalDomain baseDomain;
  inherit (cfg) mediaDir;

  cfg = config.services.jellyfin;
in
{
  options.services.jellyfin = {
    mediaDir = lib.mkOption {
      type = lib.types.path;
      default = cfg.dataDir;
    };
  };

  config = lib.mkIf cfg.enable {

    users.users.${server.user}.extraGroups = [
      "nextcloud"

      "video"
      "render"
    ];

    services = {
      jellyfin = {
        inherit (server) user group;
        openFirewall = true;

        hardwareAcceleration = {
          enable = true;
          device = "/dev/dri/renderD128";
          type = "vaapi";
        };

        # Jellyfin only writes encoding.xml on first start by default. Without
        # this, the options below are ignored because encoding.xml already exists.
        forceEncodingConfig = true;

        transcoding = {
          # This is separate from hardwareAcceleration.enable and defaults to false.
          enableHardwareEncoding = true;

          hardwareEncodingCodecs = {
            av1 = true;
            hevc = true;
          };
          hardwareDecodingCodecs = {
            av1 = true;
            vp9 = true;
            h264 = true;
            hevc = true;
            hevc10bit = true;
            hevcRExt10bit = true;
            hevcRExt12bit = true;
          };
        };
      };

      nginx = {
        upstreams.jellyfin.servers."127.0.0.1:8096" = { };

        virtualHosts."film.${baseDomain}".locations = {
          "/metrics" = {
            proxyPass = "http://jellyfin";
            proxyWebsockets = true;
            internalOnly = true;
          };

          "/" = {
            proxyPass = "http://jellyfin";
            proxyWebsockets = true;
          };
        };

        virtualHosts."film.${internalDomain}" = {
          isInternal = true;

          locations."/" = {
            proxyPass = "http://jellyfin";
            proxyWebsockets = true;
          };
        };
      };

      alloy.scrape.jellyfin.port = 8096;
    };

    syde.server.samba.shares = {
      Musik = {
        path = "/mnt/tank/jellyfin/Musik";
      };
    };

    # NOTE(2025-08-01 Simon Yde): remember to set `known proxy` option in jellyfin admin console under `Networking`.
    syde.services.fail2ban.jails.jellyfin = {
      serviceName = "jellyfin";
      failRegex = "^.*Authentication request for .* has been denied \\(IP: <HOST>\\)\\..*$";
    };

    systemd.services.jellyfin.environment.MALLOC_TRIM_THRESHOLD_ = "131072";
    systemd.tmpfiles.rules = [ "d ${mediaDir} 0775 ${server.user} ${server.group} - -" ];
  };
}
