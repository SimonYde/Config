{
  pkgs,
  lib,
  config,
  username,
  ...
}:
let
  inherit (lib) mkDefault mkOverride mkForce;
in
{

  imports = [
    ./.
    ./base/theming/nixos.nix

    ./applications/netbird-client.nix
    ./applications/secure-boot.nix
  ];

  home-manager.users.${username}.imports = [
    ./home-manager/gui
  ];

  boot = {
    plymouth.enable = true;
    consoleLogLevel = 3;
    kernelParams = [ "quiet" ];

    initrd.availableKernelModules = [
      "nvme"
      "xhci_pci"
      "ahci"
      "usb_storage"
      "sd_mod"
    ];

    loader = {
      efi.canTouchEfiVariables = true;

      systemd-boot = {
        enable = true;
        editor = false;
      };
    };
  };

  console = {
    earlySetup = true;
    useXkbConfig = true;
    font = "ter-i24n";
    packages = [ pkgs.terminus_font ];
  };

  environment.systemPackages =
    with pkgs;
    [ ]
    ++ lib.optionals config.services.ratbagd.enable [
      piper
    ];

  fonts.fontconfig.subpixel.rgba = "rgb";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "da_DK.UTF-8";
    LC_IDENTIFICATION = "da_DK.UTF-8";
    LC_MEASUREMENT = "da_DK.UTF-8";
    LC_MONETARY = "da_DK.UTF-8";
    LC_NAME = "da_DK.UTF-8";
    LC_NUMERIC = "da_DK.UTF-8";
    LC_PAPER = "da_DK.UTF-8";
    LC_TELEPHONE = "da_DK.UTF-8";
    LC_TIME = "da_DK.UTF-8";
  };

  networking = {
    useDHCP = mkDefault true;

    networkmanager = {
      enable = true;
      plugins = mkOverride 99 [ ];
      wifi.macAddress = "random";
      connectionConfig."connection.mdns" = 2; # enabled
    };
  };

  hardware = {
    bluetooth = {
      enable = mkDefault true;
      settings.General.Experimental = true;
    };

    steam-hardware.enable = true;
    uinput.enable = true;

    enableRedistributableFirmware = true;
  };

  services = {
    oo7.enable = true;

    pipewire = {
      enable = true;
      wireplumber.enable = true;
      pulse.enable = true;

      alsa = {
        enable = true;
        support32Bit = true;
      };
    };

    resolved = {
      enable = true;
      settings.Resolve.FallbackDNS = mkForce [ "" ];
    };

    udisks2.enable = true;
  };

  security.rtkit.enable = true;
  # Keep the oo7 keyring password in sync when the account password changes.
  security.pam.services.passwd.oo7.enable = true;

  security.polkit = {
    enable = true;
    extraConfig = # javascript
      ''
        polkit.addRule(function(action, subject) {
          var unit = action.lookup("unit");
          if (action.id == "org.freedesktop.systemd1.manage-units" &&
              subject.user == "${username}" &&
              action.lookup("verb") == "start" &&
              unit && (unit.indexOf("specialisation-switch@") === 0)) {
            return polkit.Result.YES;
          }
        });
      '';
  };

  users.users.${username}.extraGroups = [ "netbird" ];
}
