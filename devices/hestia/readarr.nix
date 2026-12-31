{ config, ... }:
let
  inherit (config.syde) server;
  inherit (server) internalDomain;
in
{
  services = {
    readarr = {
      enable = true;
      inherit (server) user group;
    };

    nginx = {
      upstreams.readarr.servers."127.0.0.1:8787" = { };

      virtualHosts."readarr.${internalDomain}" = {
        isInternal = true;

        locations."/" = {
          proxyPass = "http://readarr";
          proxyWebsockets = true;
        };
      };

    };
  };
}
