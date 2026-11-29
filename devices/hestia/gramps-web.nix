{
  config,
  ...
}:
let
  inherit (config.syde) server;
  hostName = "aner.${server.internalDomain}";
  inherit (config.services.gramps-web) host port;
in
{
  services.gramps-web = {
    enable = true;
    baseUrl = "https://${hostName}";

    postgres = {
      enable = true;
      createLocally = true;
    };

    oidc = {
      enable = true;
      issuer = "https://${server.authDomain}/oauth2/openid/gramps-web";
      clientId = "gramps-web";
      name = "Kanidm";
      scopes = "openid email profile groups";
      # Public Kanidm client: no client secret, PKCE is mandatory.
      pkce = true;

      roleClaim = "groups";
      groupOwner = "gramps_admins@${server.authDomain}";
      groupMember = "gramps_users@${server.authDomain}";

      disableLocalAuth = true;
      autoRedirect = true;
    };
  };

  # Kanidm side (run manually):
  #   kanidm group create gramps_users
  #   kanidm group create gramps_admins
  #   kanidm group add-members gramps_admins syde
  #   kanidm system oauth2 create-public gramps-web "Gramps Web" https://aner.i.simonyde.com
  #   kanidm system oauth2 add-redirect-url gramps-web https://aner.i.simonyde.com/api/oidc/callback/custom
  #   kanidm system oauth2 prefer-short-username gramps-web
  #   kanidm system oauth2 update-scope-map gramps-web gramps_users openid email profile groups
  #   kanidm system oauth2 update-scope-map gramps-web gramps_admins openid email profile groups
  #
  # Add regular users to `gramps_users`; they receive the Gramps "member"
  # role. Members of `gramps_admins` receive the "owner" role.

  services.nginx = {
    upstreams.gramps-web.servers."${host}:${toString port}" = { };

    virtualHosts.${hostName} = {
      isInternal = true;

      locations."/" = {
        proxyPass = "http://gramps-web";
        proxyWebsockets = true;
      };
    };
  };
}
