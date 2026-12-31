{
  config,
  pkgs,
  inputs,
  username,
  lib,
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

  services.openssh.ports = [
    22
    2222
  ];

  # Reuse the shared ssh-agent from common/applications/development.nix, but
  # bridge it to the Windows OpenSSH agent instead of running a local one.
  # The socket path and the nix-daemon environment stay inherited, so this is
  # a drop-in replacement for the upstream `ssh-agent` unit.
  systemd.services.ssh-agent = {
    # wsl2-ssh-agent resolves its default socket via $HOME even when --socket
    # is given, so the system service needs HOME set (unlike ssh-agent).
    environment.HOME = "/home/${username}";

    serviceConfig = {
      ExecStart = lib.mkForce "${lib.getExe pkgs.wsl2-ssh-agent} --foreground --socket=${config.environment.variables.SSH_AUTH_SOCK}";
      Restart = "on-failure";
    };
  };

  home-manager.users.${username} = {
    programs.nushell.shellAliases = {
      ex = "win FPilot.exe";
      poweroff = "win wsl.exe --shutdown";
    };
  };
}
