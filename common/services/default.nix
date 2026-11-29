{ ... }:

{
  imports = [
    ./acme.nix
    ./gramps-web.nix
    ./netbird-proxy.nix
    ./nginx.nix
    ./oauth2-proxy.nix
    ./opencode.nix
    ./samba.nix
    ./syncthing.nix
    ./wireguard-netns.nix
  ];
}
