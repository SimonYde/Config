{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib) types mkDefault mkOption;

  cfg = config.syde.server;
in
{
  options.syde.server = {
    baseDomain = mkOption {
      type = types.str;
      default = "";
      description = ''
        Base domain name to be used to access the homelab services via reverse proxy
      '';
      example = "example.com";
    };

    authDomain = mkOption {
      type = types.str;
      default = "auth.${cfg.baseDomain}";
      description = ''
        domain name to be used for authentication flows such as OAuth2
      '';
      example = "auth.example.com";
    };

    internalDomain = mkOption {
      type = types.str;
      default = "i.${cfg.baseDomain}";
      description = ''
        base domain name used for routing internal services, such as over netbird or tailscale.
      '';
      example = "i.example.com";
    };

    wanInterface = mkOption {
      type = types.str;
      description = ''
        the name of the interface used for WAN connectivity.
      '';
      example = "eno1";
    };

    addrs = {
      v4 = mkOption {
        type = types.str;
      };
      v6 = mkOption {
        type = types.str;
      };
    };

    user = lib.mkOption {
      default = "share";
      type = lib.types.str;
      description = ''
        User to run the homelab/server services as
      '';
    };

    group = lib.mkOption {
      default = "share";
      type = lib.types.str;
      description = ''
        Group to run the homelab/server services as
      '';
    };
  };

  imports = [
    ./.
    ./applications/netbird-client.nix
  ];

  config = {
    # optimized network settings
    boot.kernel.sysctl = {
      # buffer limits: 32M max, 16M default
      "net.core.rmem_max" = 33554432;
      "net.core.wmem_max" = 33554432;
      "net.core.rmem_default" = 16777216;
      "net.core.wmem_default" = 16777216;
      "net.core.optmem_max" = 40960;

      # cloudflare uses this for balancing latency and throughput
      # https://blog.cloudflare.com/the-story-of-one-latency-spike/
      "net.ipv4.tcp_mem" = "786432 1048576 26777216";
      "net.ipv4.tcp_rmem" = "4096 1048576 2097152";
      "net.ipv4.tcp_wmem" = "4096 65536 16777216";

      # https://nateware.com/2013/04/06/linux-network-tuning-for-2013/
      "net.core.netdev_max_backlog" = 100000;
      "net.core.netdev_budget" = 100000;
      "net.core.netdev_budget_usecs" = 100000;

      "net.ipv4.tcp_max_syn_backlog" = 30000;
      "net.ipv4.tcp_max_tw_buckets" = 2000000;
      "net.ipv4.tcp_tw_reuse" = 1;
      "net.ipv4.tcp_fin_timeout" = 10;

      "net.ipv4.udp_rmem_min" = 8192;
      "net.ipv4.udp_wmem_min" = 8192;
    };

    users = {
      groups.${cfg.group} = {
        gid = 992;
      };
      users.${cfg.user} = {
        inherit (cfg) group;
        uid = 994;
        isSystemUser = true;
      };
    };

    # Save some space on servers
    environment.defaultPackages = [ ];
    documentation.enable = false;

    networking = {
      firewall.enable = true;
      firewall.logRefusedConnections = false;
      useDHCP = mkDefault true;
      # FIXME: remove after kernel update
      nftables.tables.cve_2026_98432 = {
        name = "cve_2026_98432";
        family = "inet";
        content = ''
          chain input {
            type filter hook input priority -310; policy accept;
            ip protocol tcp ip hdrlength > 5 counter drop;
          }
        '';
      };
    };

    services.tailscale.enable = true;
    services.networkd-dispatcher = {
      enable = true;
      rules.tailscale-perf = {
        onState = [ "routable" ];
        script = ''
          #!${pkgs.runtimeShell}
          ${lib.getExe pkgs.ethtool} -K ${cfg.wanInterface} rx-udp-gro-forwarding on rx-gro-list off
        '';
      };
    };

    systemd.services.alloy.environment.ALLOY_NODE_KIND = "server";
  };
}
