{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkForce mkIf;
  inherit (config.syde) server;
  cfg = config.services.adguardhome;
in
{
  config = mkIf cfg.enable {
    networking.interfaces.lo.ipv4.addresses = [
      {
        address = "127.0.0.1";
        prefixLength = 8;
      } # default loopback
      {
        address = "127.0.0.2";
        prefixLength = 8;
      } # AGH's dedicated loopback
    ];

    services = {
      adguardhome.settings = {
        http.address = "127.0.0.2:5553";
        dns = {
          port = 53;
          bind_hosts = [
            "127.0.0.2"
            "192.168.1.200" # LAN IP
            "100.109.102.169" # netbird
            "fdfa:fe4a:6cb4:6dc1:fe37:3e8f:729a:bfd7" # netbird
          ];
          upstream_dns = [
            "[/i.simonyde.com/]127.0.0.1:5053"
            "[/nodes.nb.simonyde.com/]127.0.0.1:5053"
            "quic://9.9.9.9"
            "quic://149.112.112.112"
          ];
          fallback_dns = mkForce [ ];
        };
        filtering = {
          protection_enabled = true;
          filtering_enabled = true;

          parental_enabled = false; # Parental control-based DNS requests filtering.
          safe_search = {
            enabled = false; # Enforcing "Safe search" option for search engines, when possible.
          };
        };
        filters =
          map
            (url: {
              inherit url;
              enabled = true;
            })
            [
              "https://adguardteam.github.io/HostlistsRegistry/assets/filter_9.txt" # The Big List of Hacked Malware Web Sites
              "https://adguardteam.github.io/HostlistsRegistry/assets/filter_11.txt" # malicious url blocklist
              "https://raw.githubusercontent.com/blocklistproject/Lists/master/smart-tv.txt" # smart tv telemetry
              "https://easylist.to/easylist/easylist.txt"
              "https://easylist.to/easylist/easyprivacy.txt"
              "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/pro.txt"
              "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/rpz/native.apple.txt"
              "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/rpz/native.winoffice.txt"
              "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/rpz/native.samsung.txt"
            ];
      };

      resolved.settings.Resolve = {
        # Forward all queries to AdGuard Home
        DNS = [ "127.0.0.2" ];
        FallbackDNS = lib.mkForce [ "" ];

        # Route ALL queries through this upstream (catch-all routing domain)
        # Without ~. resolved may prefer per-link DHCP nameservers instead
        Domains = [ "~." ];

        DNSStubListener = "yes";
        DNSSEC = false;
      };

      alloy.scrape.adguard.port = 9618;

      nginx = {
        upstreams.adguard.servers."127.0.0.2:5553" = { };

        virtualHosts."adguard.${server.internalDomain}".locations."/" = {
          proxyPass = "http://adguard";
          proxyWebsockets = true;
        };
      };

    };

    networking.firewall = {
      allowedUDPPorts = [ 53 ];
      allowedTCPPorts = [ 53 ];
    };

    # AdGuard Home binds the NetBird overlay addresses, but on boot NetBird
    # needs DNS (via systemd-resolved -> AdGuard Home) to reach its management
    # server before it can assign those addresses.  Allowing non-local binds
    # lets AdGuard Home start and serve DNS before NetBird connects, and then
    # seamlessly receive queries on the overlay addresses once nb0 comes up.
    boot.kernel.sysctl = {
      "net.ipv4.ip_nonlocal_bind" = true;
      "net.ipv6.ip_nonlocal_bind" = true;
    };

    systemd.services.netbird.after = [ "adguardhome.service" ];

    systemd.services.prometheus-adguard-exporter = {
      description = "Prometheus exporter for AdGuard Home";
      wantedBy = [ "multi-user.target" ];
      after = [
        "network-online.target"
        "adguardhome.service"
      ];
      wants = [ "network-online.target" ];

      environment = {
        BIND_ADDR = "127.0.0.1:9618";
        ADGUARD_SERVERS = "http://${cfg.settings.http.address}";
        ADGUARD_USERNAMES = "metrics";
        ADGUARD_PASSWORDS = "metrics";
      };

      serviceConfig = {
        ExecStart = lib.getExe pkgs.adguard-exporter;
        Restart = "on-failure";
        RestartSec = "5s";

        DynamicUser = true;
        NoNewPrivileges = true;
        PrivateTmp = true;
        PrivateDevices = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectControlGroups = true;
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
        ];
        RestrictNamespaces = true;
        RestrictRealtime = true;
        LockPersonality = true;
        MemoryDenyWriteExecute = true;
        SystemCallArchitectures = "native";
      };
    };
  };
}
