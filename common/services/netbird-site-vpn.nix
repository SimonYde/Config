{
  config,
  lib,
  ...
}:
let
  inherit (lib)
    concatStringsSep
    hasInfix
    mkDefault
    mkEnableOption
    mkIf
    mkOption
    optionalString
    types
    ;

  cfg = config.services.netbird-site-vpn;
  nbIface = config.services.netbird.clients.default.interface;

  v4Cidrs = builtins.filter (cidr: !(hasInfix ":" cidr)) cfg.lanCidrs;
  v6Cidrs = builtins.filter (cidr: hasInfix ":" cidr) cfg.lanCidrs;

  toSet = concatStringsSep ", ";
in
{
  options.services.netbird-site-vpn = {
    enable = mkEnableOption "NetBird site-to-VPN routing for local networks";

    lanCidrs = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "192.168.1.0/24" ];
      description = ''
        LAN CIDRs whose client traffic should be forwarded and masqueraded
        onto the NetBird interface. Both IPv4 and IPv6 CIDRs are supported.
      '';
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.lanCidrs != [ ];
        message = "services.netbird-site-vpn.lanCidrs must contain at least one LAN CIDR when enabled";
      }
    ];

    # The NetBird client installs its own routing/NAT rules when it is acting
    # as a routing peer. Keep the prerequisites and explicit forwarding/NAT
    # rules here as well so site-to-VPN does not depend on those generated
    # rules remaining in place across NetBird updates.
    boot.kernel.sysctl = {
      "net.ipv4.conf.all.forwarding" = mkDefault true;
      "net.ipv6.conf.all.forwarding" = mkDefault true;
    };

    services.netbird.useRoutingFeatures = mkDefault "both";

    networking = {
      # Return traffic is handled by conntrack; only LAN-originated traffic
      # heading into the NetBird interface needs an explicit forward accept.
      firewall.extraForwardRules = concatStringsSep "\n" (
        (lib.optional (v4Cidrs != [ ]) ''
          oifname "${nbIface}" ip saddr { ${toSet v4Cidrs} } accept
        '')
        ++ (lib.optional (v6Cidrs != [ ]) ''
          oifname "${nbIface}" ip6 saddr { ${toSet v6Cidrs} } accept
        '')
      );

      nftables.tables.nb-site-vpn = {
        family = "inet";
        content = ''
          chain postrouting-nat {
            type nat hook postrouting priority srcnat; policy accept;
            ${optionalString (v4Cidrs != [ ]) ''
              oifname "${nbIface}" ip saddr { ${toSet v4Cidrs} } counter masquerade
            ''}
            ${optionalString (v6Cidrs != [ ]) ''
              oifname "${nbIface}" ip6 saddr { ${toSet v6Cidrs} } counter masquerade
            ''}
          }
        '';
      };
    };
  };
}
