{
  config,
  pkgs,
  inputs,
  username,
  ...
}:
{
  imports = [
    inputs.nixos-wsl.nixosModules.default
    ./.
  ];

  syde.development.enable = true;

  environment.systemPackages = with pkgs; [
    wsl-open
    xdg-utils
  ];

  wsl = {
    enable = true;
    defaultUser = username;
    startMenuLaunchers = false;
    useWindowsDriver = true;

    interop.includePath = false;

    wslConf = {
      automount.root = "/mnt";
      network.hostname = config.networking.hostName;
    };
  };

  networking.firewall.enable = false;

  home-manager.users.${username} = {
    programs.nushell.shellAliases = {
      ex = "win FPilot.exe";
      poweroff = "win wsl.exe --shutdown";
    };
  };
}
