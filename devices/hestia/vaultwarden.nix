{ config, inputs, ... }:
let
  inherit (config.syde) server email;

  vaultwardenUrl = "https://password.${server.baseDomain}";
  kanidmClientId = "vaultwarden";
in
{
  # Kanidm side (run manually):
  #   kanidm group create vaultwarden_users
  #   kanidm system oauth2 create vaultwarden "Vaultwarden" https://password.tmcs.dk
  #   kanidm system oauth2 add-redirect-url vaultwarden https://password.tmcs.dk/identity/connect/oidc-signin
  #   kanidm system oauth2 update-scope-map vaultwarden vaultwarden_users openid email profile
  #   kanidm group add-members vaultwarden_users <user>
  #   kanidm system oauth2 show-basic-secret vaultwarden
  #
  # Add the resulting secret to the vaultwarden age environment file:
  #   SSO_CLIENT_SECRET=<basic secret>
  age.secrets.vaultwarden = {
    file = "${inputs.secrets}/vaultwarden.age";
    owner = "vaultwarden";
  };

  services = {
    vaultwarden = {
      enable = true;

      dbBackend = "postgresql";

      environmentFile = config.age.secrets.vaultwarden.path;

      config = {
        ROCKET_ADDRESS = "127.0.0.1";
        ROCKET_PORT = 8881;

        SMTP_FROM = email.fromAddress;
        SMTP_USERNAME = email.smtpUsername;
        SMTP_HOST = email.smtpServer;

        DATABASE_URL = "postgresql://vaultwarden@/vaultwarden";

        DOMAIN = vaultwardenUrl;
        SIGNUPS_ALLOWED = false;

        SSO_ENABLED = true;
        SSO_AUTHORITY = "https://${server.authDomain}/oauth2/openid/${kanidmClientId}";
        SSO_CLIENT_ID = kanidmClientId;
        # SSO_CLIENT_SECRET comes from the environmentFile above.
        SSO_SCOPES = "email profile";
        # Keep Vaultwarden invite-only: existing accounts are linked by email on
        # first SSO login, but SSO cannot create new accounts. Set this to true
        # if membership of the Kanidm group should be enough to get an account.
        SSO_SIGNUPS_ALLOWED = true;
        SSO_SIGNUPS_MATCH_EMAIL = true;
        # Uncomment once SSO works to disable master-password login. Note that
        # some Bitwarden clients handle SSO redirects poorly, and the master
        # password is still required to unlock the vault.
        # SSO_ONLY = true;
        #
        # Kanidm does not implement offline_access. If clients end up stuck
        # with an expired session, let Vaultwarden manage the session instead.
        # SSO_AUTH_ONLY_NOT_SESSION = true;

        PUSH_ENABLED = true;

        # NOTE(2026-11-08 Simon Yde): better passkey support
        EXPERIMENTAL_CLIENT_FEATURE_FLAGS = "fill-assist-targeting-rules,pm-30529-webauthn-related-origins";
      };
    };

    postgresql = {
      enable = true;
      ensureDatabases = [ "vaultwarden" ];
      ensureUsers = [
        {
          name = "vaultwarden";
          ensureDBOwnership = true;
        }
      ];
    };

    nginx = {
      upstreams.vaultwarden.servers."127.0.0.1:8881" = { };
      virtualHosts."password.${server.baseDomain}".locations = {
        "/" = {
          proxyPass = "http://vaultwarden";
          proxyWebsockets = true;
        };

        # The admin panel is only reachable from internal networks.
        "~* ^/admin" = {
          proxyPass = "http://vaultwarden";
          proxyWebsockets = true;
          internalOnly = true;
        };
      };
    };
  };

  syde.services.fail2ban.jails = {
    vaultwarden-login = {
      serviceName = "vaultwarden";
      failRegex = "^.*?Username or password is incorrect. Try again. IP: <ADDR>. Username:.*$";
    };

    vaultwarden-admin = {
      serviceName = "vaultwarden";
      failRegex = "^.*Invalid admin token. IP: <ADDR>.*$";
    };
  };

  # make sure we don't crash because postgres isn't ready
  systemd.services.vaultwarden.after = [ "postgresql.service" ];
}
