{ lib, inputs, pkgs, ... }:
let
  inherit (lib) mkForce;
in
{
  imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

  environment.systemPackages = with pkgs; [ sbctl ];

  boot = {
    loader.systemd-boot.enable = mkForce false;

    lanzaboote = {
      enable = true;
      configurationLimit = 9;
      pkiBundle = "/var/lib/sbctl";

      autoGenerateKeys.enable = true;
      autoEnrollKeys = {
        enable = true;
        autoReboot = true;
        includeFirmwareBuiltinKeys = true;
      };
    };
  };
}
