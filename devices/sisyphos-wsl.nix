{ lib, pkgs, ... }:
{
  system.stateVersion = "26.11";

  systemd.oomd.enable = lib.mkForce true;
  services.syncthing.enable = false;
}
