{ config, ... }:
let
  netbirdInterface = config.services.netbird.clients.default.interface;
  tailscaleInterface = config.services.tailscale.interfaceName;
in
{
  services = {
    resolved.enable = true;

    netbird = {
      # useRoutingFeatures = "server";

      clients.default = {
        name = "netbird";
        interface = "nb0";
        port = 51823;

        # systemd-resolved already owns port 53; keep NetBird's resolver on its fallback port and tell resolved where to send NetBird queries.
        dns-resolver = {
          address = "127.0.0.1";
          port = 5053;
        };

        # `netbird login` treats a "console"-only NB_LOG_FILE as "no daemon" and
        # runs its foreground path, which ignores --management-url and falls back
        # to the hosted NetBird management/IdP. Adding a real log file keeps the
        # CLI talking to the daemon, where the flag is honored and persisted.
        environment.NB_LOG_FILE = "console,${config.services.netbird.clients.default.dir.state}/client.log";
        environment.NB_ENABLE_PQ_MLKEM = "true";
      };
    };
  };

  # needed for netbird to access resolved
  security.polkit.enable = true;

  systemd = {
    network.wait-online.ignoredInterfaces = [ netbirdInterface ];

    services.netbird = {
      after = [ "tailscaled.service" ];

      # debug hanging connections maybe
      environment.NB_WG_DEBUG = "true";
    };
  };

  networking = {
    firewall = {
      allowedUDPPorts = [ config.services.netbird.clients.default.port ];
      trustedInterfaces = [ netbirdInterface ];
    };

    # Tailscale and NetBird both use the CGNAT range (100.64.0.0/10). Headscale
    # grants the `disable-linux-cgnat-drop-rule` node capability so tailscaled
    # stops dropping NetBird's IPv4 overlay packets (see
    # devices/eunomia/headscale/policy.hujson). That also removes Tailscale's
    # anti-spoofing rule for CGNAT sources on non-tailscale interfaces, so
    # reimplement it here: only the overlay interfaces may receive packets with
    # a CGNAT source address. Everything else still reaches NetBird's own
    # overlay and Tailscale's tailnet unchanged.
    nftables.tables.cgnat-antispoof = {
      family = "inet";
      content = ''
        chain input {
          type filter hook input priority raw + 5; policy accept;

          iifname "${netbirdInterface}" return
          iifname "${tailscaleInterface}" return
          iifname "lo" return
          ip saddr 100.64.0.0/10 counter drop
        }
      '';
    };
  };
}
