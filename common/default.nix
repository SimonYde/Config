{
  lib,
  pkgs,
  config,
  inputs,
  username,
  ...
}:

let
  inherit (lib)
    mkForce
    getExe
    mkDefault
    mapAttrs
    ;
  keys = import ../keys.nix;
in
{
  imports = [
    inputs.agenix.nixosModules.default
    inputs.home-manager.nixosModules.default
    inputs.ncro.nixosModules.default

    ./base/nix-settings.nix

    ./services
    ./hardware
    ./applications
  ];

  age = {
    ageBin = getExe pkgs.rage;
    identityPaths = [ "/etc/agenix/id" ];
  };

  system.stateVersion = mkDefault (throw "stateVersion should be defined.");

  i18n.defaultLocale = "en_GB.UTF-8";

  time.timeZone = mkDefault "Europe/Copenhagen";

  documentation.nixos.enable = false;

  boot = {
    tmp = {
      useTmpfs = true;
      tmpfsSize = "100%";
    };

    initrd.systemd = {
      emergencyAccess = true;
    };

    # enable TCP BBR for hopefully better utilization
    kernel.sysctl."net.ipv4.tcp_congestion_control" = "bbr";
  };

  zramSwap.enable = true;

  nix = {
    package = mkDefault inputs.lix.packages.${pkgs.stdenv.hostPlatform.system}.default;
    channel.enable = false;

    distributedBuilds = true;
    daemonCPUSchedPolicy = "batch";
    settings = {
      nix-path = [
        "nixpkgs=flake:nixpkgs"
        "self=flake:self"
      ];
      trusted-users = [ username ];
      substituters = mkForce [
        "http://localhost${config.services.ncro.settings.server.listen}"
      ];
    };
  };

  programs = {
    command-not-found.enable = false;

    fish.enable = true; # TODO(2026-03-10 Simon Yde): for system completions.

    ssh.knownHosts = mapAttrs (_: key: { publicKey = key; }) keys;

    nh = {
      enable = true;

      clean = {
        enable = true;
        extraArgs = "--keep 2 --nogcroots";
        dates = "daily";
      };
    };
  };

  networking.nftables.enable = true;

  # Use Rust implementation of `sudo`
  security = {
    sudo.enable = false;
    sudo-rs.enable = true;
  };

  services = {
    orca.enable = false;
    speechd.enable = false;

    dbus.implementation = "broker";

    journald.settings.Journal.SystemMaxUse = "2G";

    openssh = {
      enable = true;

      settings = {
        KbdInteractiveAuthentication = false;
        PasswordAuthentication = false;
        AllowAgentForwarding = true;
      };
    };

    ncro = {
      enable = true;

      settings = {
        server = {
          listen = ":10100";
        };

        upstreams = [
          {
            url = "https://simonyde.cachix.org";
            priority = 5;
            public_key = "simonyde.cachix.org-1:8NLbpUJlsbus5yewqulyiHTxXR6ZtWF0p0O1bRYS94w=";
            on_unavailable = "skip";
          }
          {
            url = "https://cache.nixos.org";
            priority = 10;
            public_key = "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=";
          }
          {
            url = "https://nix-community.cachix.org";
            priority = 20;
            public_key = "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs=";
            on_unavailable = "skip";
          }
          {
            url = "https://cache.lantian.pub/lantian";
            priority = 30;
            public_key = "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=";
            on_unavailable = "skip";
          }
        ];
      };
    };
  };

  environment.shells = [ pkgs.nushell-wrapped ];
  environment.localBinInPath = true;
  environment.sessionVariables = {
    NH_SHOW_ACTIVATION_LOGS = 1;
  };

  users = {
    mutableUsers = mkDefault false;

    users = {
      root = {
        shell = pkgs.nushell-wrapped;

        openssh.authorizedKeys.keys = [
          keys.syde
          keys.syde-pq
        ];
      };

      ${username} = {
        isNormalUser = true;
        shell = pkgs.nushell-wrapped;
        hashedPasswordFile = "${inputs.secrets}/pc-password";
        description = "Simon Yde";
        extraGroups = [ "wheel" ];

        openssh.authorizedKeys.keys = [
          keys.syde
          keys.syde-pq
        ];
      };
    };
  };

  home-manager = {
    backupFileExtension = "backup";

    extraSpecialArgs = { inherit inputs; };

    useGlobalPkgs = true;
    useUserPackages = true;

    users.${username}.imports = [ ./home-manager ];
    users.root.imports = [ ./home-manager ];
  };

  systemd = {
    oomd = {
      enableUserSlices = true;
      enableRootSlice = true;
    };

    # Just in case, reserve memory for sshd
    services.sshd.serviceConfig.MemoryMin = "100M";

    # Clean up /var/tmp/nix way more often
    tmpfiles.rules = [ "d /var/tmp/nix 1777 root root 1d" ];

    services.ensure-agenix-identity = {
      wantedBy = [ "multi-user.target" ];
      description = "Ensure an agenix identity for this host exists";
      unitConfig.ConditionPathExists = "!/etc/agenix/id";
      serviceConfig.Type = "oneshot";

      path = [
        pkgs.coreutils
        pkgs.rage
      ];
      script = ''
        mkdir -m 600 -p /etc/agenix
        rage-keygen -o /etc/agenix/id
      '';
    };
  };

  system = {
    # Better version tracking
    nixos =
      let
        meta = inputs.nixpkgs;
      in
      {
        versionSuffix = ".${
          lib.substring 0 8 (meta.lastModifiedDate or meta.nixpkgs.lastModified or "19700101")
        }.${meta.shortRev or "dirty"}";
        revision = meta.rev or "dirty";
      };
    configurationRevision = inputs.self.rev or "dirty";

    # Disable some unnecessary tools
    tools = {
      nixos-build-vms.enable = false;
      nixos-enter.enable = false;
      nixos-generate-config.enable = false;
      nixos-install.enable = false;
      nixos-option.enable = false;
    };
  };
}
