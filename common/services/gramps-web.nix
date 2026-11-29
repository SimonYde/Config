# Native NixOS service for Gramps Web (gramps-web + gramps-web-api).
#
# Example:
#
#   services.gramps-web = {
#     enable = true;
#     baseUrl = "https://gramps.${config.syde.server.baseDomain}";
#     nginx.enable = true;
#
#     postgres = {
#       enable = true;
#       createLocally = true; # or false, with host/user/passwordFile for an
#                             # existing PostgreSQL server
#       familyTree = true;    # multi-tree SharedPostgreSQL; create trees via UI
#     };
#   };
#
# The user database, search index and (optionally) family trees can live in
# PostgreSQL.  Without postgres.enable everything is stored as SQLite files
# under dataDir.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    concatMapStringsSep
    optionalString
    unique
    ;

  cfg = config.services.gramps-web;

  # The packaging lives in the gramps-web-nix flake.  It builds a
  # self-contained Python package set so the host's python3Packages are left
  # untouched (Gramps needs a fairly specific PyGObject/Gramps combination).
  grampsPython = import ./gramps-web-python.nix {
    inherit pkgs;
    grampsWebSrc = inputs.gramps-web-nix;
  };
  frontend = pkgs.callPackage (inputs.gramps-web-nix + "/pkgs/frontend.nix") { };

  pythonEnv = grampsPython.withPackages (ps: [
    ps.gramps-web-api
    ps.gunicorn
    ps.celery
  ]);

  # `gramps_webapi user migrate` runs `alembic upgrade head` from its cwd.
  migrationsDir = "${grampsPython.pkgs.gramps-web-api}/share/gramps-web-api";

  # Gramps loads these through GObject-Introspection at import time.  We start
  # gunicorn directly instead of the package's wrapped entry point, so the
  # typelib path has to be provided here.
  typelibPkgs = with pkgs; [
    gobject-introspection
    at-spi2-core
    gtk3
    glib.out
    pango.out
    gdk-pixbuf
    gexiv2_0_10
    osm-gps-map
    harfbuzz
  ];
  giTypelibPath = concatMapStringsSep ":" (p: "${p}/lib/girepository-1.0") typelibPkgs;

  # Tools Celery shells out to (thumbnails, OCR, reports, media export).
  runtimePkgs = with pkgs; [
    ffmpeg-headless
    tesseract
    poppler-utils
    graphviz
    ghostscript
  ];

  # PostgreSQL addons from the Gramps addon repository.  SharedPostgreSQL is
  # the only backend that stores a complete tree in PostgreSQL (the older
  # PostgreSQL addon is deprecated upstream but still shipped for migration).
  addonRev = "2cbbbafefdea887bee37c5ba890e332bcacd2ed5";
  addons = pkgs.runCommand "gramps-web-addons-${addonRev}" { } ''
    mkdir -p $out/plugins
    ${pkgs.gzip}/bin/gzip -dc ${
      pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/gramps-project/addons/${addonRev}/gramps60/download/PostgreSQL.addon.tgz";
        hash = "sha256-VJazM9hakzXcwek1bKiuaXlAsRBmzHluEWCFwx2JqzU=";
      }
    } | ${pkgs.gnutar}/bin/tar -xf - -C $out/plugins
    ${pkgs.gzip}/bin/gzip -dc ${
      pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/gramps-project/addons/${addonRev}/gramps60/download/SharedPostgreSQL.addon.tgz";
        hash = "sha256-EuqDkTCzrrzaJZ0JaBR4aygS1MjZyiGBFgSI0yhghPY=";
      }
    } | ${pkgs.gnutar}/bin/tar -xf - -C $out/plugins
  '';

  renderValue =
    value:
    if builtins.isBool value then
      (if value then "true" else "false")
    else if builtins.isList value then
      builtins.toJSON value
    else
      toString value;

  settingsEnv = builtins.mapAttrs (_: renderValue) cfg.settings;

  # The Gramps Web API reads GRAMPSWEB_<KEY> from the environment, using a
  # double underscore for nested dict settings.
  postgresEnv = lib.optionalAttrs cfg.postgres.enable {
    PGHOST = cfg.postgres.host;
    PGPORT = toString cfg.postgres.port;
    PGUSER = cfg.postgres.user;

    GRAMPSWEB_POSTGRES_HOST = cfg.postgres.host;
    GRAMPSWEB_POSTGRES_PORT = toString cfg.postgres.port;
    GRAMPSWEB_POSTGRES_USER = cfg.postgres.user;

    GRAMPSWEB_USER_DB_URI = "postgresql:///${cfg.postgres.userDatabase}";
    GRAMPSWEB_SEARCH_INDEX_DB_URI = "postgresql:///${cfg.postgres.searchIndexDatabase}";
  };

  familyTreeEnv = lib.optionalAttrs (cfg.postgres.enable && cfg.postgres.familyTree) {
    # A shared PostgreSQL database cannot be discovered by tree name, so the
    # only supported mode is multi-tree; create trees through the web UI/API.
    GRAMPSWEB_TREE = "*";
    GRAMPSWEB_MEDIA_PREFIX_TREE = "true";
    GRAMPSWEB_NEW_DB_BACKEND = "sharedpostgresql";
  };

  localDatabaseEnv = lib.optionalAttrs (!cfg.postgres.enable) {
    GRAMPSWEB_USER_DB_URI = "sqlite:///${cfg.dataDir}/data/users.sqlite";
    GRAMPSWEB_SEARCH_INDEX_DB_URI = "sqlite:///${cfg.dataDir}/indexdir/search_index.db";
  };

  redisUrl =
    if cfg.redis.url != null then
      cfg.redis.url
    else if cfg.redis.createLocally then
      "redis+socket:///run/redis-gramps-web/redis.sock"
    else
      "redis://127.0.0.1:6379/0";

  commonEnv = {
    GRAMPSHOME = cfg.dataDir;
    GRAMPSWEB_TREE = cfg.tree;
    GRAMPSWEB_BASE_URL =
      if cfg.baseUrl != null then
        cfg.baseUrl
      else if cfg.nginx.enable then
        "https://${cfg.nginx.hostName}"
      else
        "http://localhost:${toString cfg.port}";
    GRAMPSWEB_STATIC_PATH = "${cfg.package}/share/gramps-web/static";
    GRAMPSWEB_MEDIA_BASE_DIR = "${cfg.dataDir}/media";
    GRAMPSWEB_THUMBNAIL_CACHE_CONFIG__CACHE_DIR = "${cfg.dataDir}/cache/thumbnails";
    GRAMPSWEB_REQUEST_CACHE_CONFIG__CACHE_DIR = "${cfg.dataDir}/cache/request_cache";
    GRAMPSWEB_PERSISTENT_CACHE_CONFIG__CACHE_DIR = "${cfg.dataDir}/cache/persistent_cache";
    GRAMPSWEB_REPORT_DIR = "${cfg.dataDir}/cache/reports";
    GRAMPSWEB_EXPORT_DIR = "${cfg.dataDir}/cache/export";
    GRAMPSWEB_BACKUP_DIR = "${cfg.dataDir}/backups";
    GI_TYPELIB_PATH = giTypelibPath;
    XDG_CACHE_HOME = "${cfg.dataDir}/cache";
    TMPDIR = "${cfg.dataDir}/tmp";
    PYTHONDONTWRITEBYTECODE = "1";
    OMP_NUM_THREADS = "1";
  };

  # Celery is only used when the worker is enabled; otherwise the API runs
  # tasks synchronously (CELERY_CONFIG stays empty).
  celeryEnv = lib.optionalAttrs cfg.celery.enable {
    GRAMPSWEB_CELERY_CONFIG__broker_url = redisUrl;
    GRAMPSWEB_CELERY_CONFIG__result_backend = redisUrl;
  };

  serviceEnv =
    commonEnv
    // postgresEnv
    // familyTreeEnv
    // localDatabaseEnv
    // oidcEnv
    // celeryEnv
    // settingsEnv;

  # Secrets are read at start-up so they never enter the world-readable store.
  secretsScript = ''
    ${optionalString (cfg.secretKeyFile != null) ''
      export GRAMPSWEB_SECRET_KEY="$(cat ${cfg.secretKeyFile})"
    ''}
    ${optionalString (cfg.secretKeyFile == null) ''
      if [ ! -s "${cfg.dataDir}/secret_key" ]; then
        tmp="$(umask 077; ${pkgs.coreutils}/bin/mktemp "${cfg.dataDir}/.secret_key.XXXXXX")"
        ${pkgs.openssl}/bin/openssl rand -base64 32 > "$tmp"
        # Atomic publish: the web and Celery services may start at the same
        # time on first boot, and both must end up with the same key.
        ${pkgs.coreutils}/bin/ln "$tmp" "${cfg.dataDir}/secret_key" 2>/dev/null || true
        rm -f "$tmp"
      fi
      export GRAMPSWEB_SECRET_KEY="$(cat "${cfg.dataDir}/secret_key")"
    ''}
    ${optionalString (cfg.postgres.enable && cfg.postgres.passwordFile != null) ''
      export GRAMPSWEB_POSTGRES_PASSWORD="$(cat ${cfg.postgres.passwordFile})"
      export PGPASSWORD="$GRAMPSWEB_POSTGRES_PASSWORD"
    ''}
    ${optionalString (cfg.oidc.enable && cfg.oidc.clientSecretFile != null) ''
      export GRAMPSWEB_OIDC_CLIENT_SECRET="$(cat ${cfg.oidc.clientSecretFile})"
    ''}
  '';

  oidcGroupEnv = lib.filterAttrs (_: value: value != null) {
    GRAMPSWEB_OIDC_GROUP_OWNER = cfg.oidc.groupOwner;
    GRAMPSWEB_OIDC_GROUP_ADMIN = cfg.oidc.groupAdmin;
    GRAMPSWEB_OIDC_GROUP_EDITOR = cfg.oidc.groupEditor;
    GRAMPSWEB_OIDC_GROUP_CONTRIBUTOR = cfg.oidc.groupContributor;
    GRAMPSWEB_OIDC_GROUP_MEMBER = cfg.oidc.groupMember;
    GRAMPSWEB_OIDC_GROUP_GUEST = cfg.oidc.groupGuest;
  };

  oidcEnv = lib.optionalAttrs cfg.oidc.enable (
    {
      GRAMPSWEB_OIDC_ENABLED = "true";
      GRAMPSWEB_OIDC_ISSUER = cfg.oidc.issuer;
      GRAMPSWEB_OIDC_CLIENT_ID = cfg.oidc.clientId;
      GRAMPSWEB_OIDC_NAME = cfg.oidc.name;
      GRAMPSWEB_OIDC_ROLE_CLAIM = cfg.oidc.roleClaim;
      GRAMPSWEB_OIDC_DISABLE_LOCAL_AUTH = renderValue cfg.oidc.disableLocalAuth;
      GRAMPSWEB_OIDC_AUTO_REDIRECT = renderValue cfg.oidc.autoRedirect;
    }
    // lib.optionalAttrs (cfg.oidc.scopes != null) {
      GRAMPSWEB_OIDC_SCOPES = cfg.oidc.scopes;
    }
    // lib.optionalAttrs (cfg.oidc.pkce != null) {
      GRAMPSWEB_OIDC_PKCE = renderValue cfg.oidc.pkce;
    }
    // oidcGroupEnv
  );

  commonServiceConfig = {
    User = cfg.user;
    Group = cfg.group;
    WorkingDirectory = cfg.dataDir;
    Restart = "on-failure";
    RestartSec = "5s";

    # The service needs to write the tree directories, media and caches, and
    # talk to PostgreSQL/Redis.
    ProtectSystem = "strict";
    ProtectHome = true;
    PrivateTmp = true;
    PrivateDevices = true;
    ProtectClock = true;
    ProtectHostname = true;
    ProtectKernelLogs = true;
    ProtectKernelModules = true;
    ProtectKernelTunables = true;
    ProtectControlGroups = true;
    ProtectProc = "invisible";
    ProcSubset = "pid";
    LockPersonality = true;
    NoNewPrivileges = true;
    RestrictRealtime = true;
    RestrictSUIDSGID = true;
    SystemCallArchitectures = "native";
    UMask = "0077";
    ReadWritePaths = [ cfg.dataDir ];
  }
  // lib.optionalAttrs (cfg.environmentFile != null) {
    EnvironmentFile = "-${cfg.environmentFile}";
  };

  postgresDatabases = unique (
    [
      cfg.postgres.userDatabase
      cfg.postgres.searchIndexDatabase
    ]
    ++ lib.optional cfg.postgres.familyTree "gramps"
  );
in
{
  options.services.gramps-web = {
    enable = mkEnableOption "Gramps Web self-hosted genealogy";

    package = mkOption {
      type = types.package;
      default = frontend;
      defaultText = lib.literalExpression "the grampsjs frontend derivation";
      description = "Frontend derivation; its static files are served by the API.";
    };

    host = mkOption {
      type = types.str;
      default = "127.0.0.1";
      description = "Address gunicorn binds to.";
    };

    port = mkOption {
      type = types.port;
      default = 5000;
      description = "Port gunicorn listens on.";
    };

    workers = mkOption {
      type = types.ints.positive;
      default = 1;
      description = "Number of gunicorn workers.";
    };

    dataDir = mkOption {
      type = types.str;
      default = "/var/lib/gramps-web";
      description = "Persistent state: trees, media, caches, backups and logs.";
    };

    user = mkOption {
      type = types.str;
      default = "gramps-web";
      description = "System user to run Gramps Web as.";
    };

    group = mkOption {
      type = types.str;
      default = "gramps-web";
      description = "System group to run Gramps Web as.";
    };

    tree = mkOption {
      type = types.str;
      default = "Family Tree";
      description = ''
        Name of the single family tree (`GRAMPSWEB_TREE`).  Ignored when
        {option}`services.gramps-web.postgres.familyTree` is enabled, which
        always runs in multi-tree mode.
      '';
    };

    baseUrl = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "https://gramps.example.com";
      description = ''
        Public URL of the instance.  Defaults to the nginx virtual host when
        {option}`services.gramps-web.nginx.enable` is set, otherwise to
        `http://localhost:<port>`.
      '';
    };

    secretKeyFile = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "/run/agenix/gramps-web-secret";
      description = ''
        File containing the Flask secret key.  If null, a key is generated on
        first start and stored in {option}`dataDir`/secret_key.
      '';
    };

    environmentFile = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "/run/secrets/gramps-web.env";
      description = "Optional systemd EnvironmentFile for both services.";
    };

    settings = mkOption {
      type = types.attrsOf (
        types.oneOf [
          types.str
          types.bool
          types.int
          (types.listOf types.str)
        ]
      );
      default = { };
      example = {
        GRAMPSWEB_EMAIL_HOST = "smtp.example.com";
        GRAMPSWEB_REGISTRATION_DISABLED = true;
      };
      description = ''
        Extra `GRAMPSWEB_*` environment variables.  Nested settings use a
        double underscore, e.g. `GRAMPSWEB_THUMBNAIL_CACHE_CONFIG__CACHE_THRESHOLD`.
        Booleans are rendered as `true`/`false`.  Do not put secrets here:
        they would end up in the world-readable Nix store.  Use
        {option}`services.gramps-web.environmentFile`, {option}`services.gramps-web.secretKeyFile`,
        {option}`services.gramps-web.postgres.passwordFile` or
        {option}`services.gramps-web.oidc.clientSecretFile` instead.
      '';
    };

    postgres = {
      enable = mkEnableOption "PostgreSQL for the Gramps Web user database, search index and/or trees";

      host = mkOption {
        type = types.str;
        default = "/run/postgresql";
        example = "db.example.com";
        description = ''
          PostgreSQL host.  A path means a Unix socket directory (peer
          authentication), which is the default for a local server.
        '';
      };

      port = mkOption {
        type = types.port;
        default = 5432;
        description = "PostgreSQL port.";
      };

      user = mkOption {
        type = types.str;
        default = "gramps-web";
        description = ''
          PostgreSQL role used by Gramps Web.  With a local server and peer
          authentication this must match {option}`services.gramps-web.user`.
        '';
      };

      passwordFile = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "/run/agenix/gramps-web-postgres-password";
        description = ''
          File containing the PostgreSQL password.  Not needed for local peer
          authentication.  Can also be supplied through
          {option}`services.gramps-web.environmentFile` as `PGPASSWORD` and
          `GRAMPSWEB_POSTGRES_PASSWORD`.
        '';
      };

      createLocally = mkOption {
        type = types.bool;
        default = true;
        description = ''
          Create the databases and role on the local PostgreSQL server and
          grant ownership.  Disable this when using an existing external
          server.
        '';
      };

      userDatabase = mkOption {
        type = types.str;
        default = "grampswebuser";
        description = "Database holding Gramps Web user accounts and configuration.";
      };

      searchIndexDatabase = mkOption {
        type = types.str;
        default = "gramps";
        description = "Database holding the search index.";
      };

      familyTree = mkOption {
        type = types.bool;
        default = false;
        description = ''
          Store family trees in PostgreSQL using the SharedPostgreSQL addon.
          This enables multi-tree mode (`GRAMPSWEB_TREE = "*"`); create trees
          through the web UI or `POST /api/trees/`.  The tree database name is
          fixed to `gramps` by the Gramps addon.
        '';
      };
    };

    redis = {
      createLocally = mkOption {
        type = types.bool;
        default = true;
        description = "Run a local Redis instance for the Celery broker.";
      };

      url = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "redis://127.0.0.1:6379/0";
        description = ''
          Redis URL.  When null and {option}`services.gramps-web.redis.createLocally` is true, a
          local Redis server listening on a Unix socket is used.
        '';
      };
    };

    celery = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = ''
          Run the Celery worker for background tasks (thumbnails, imports,
          reports, exports).  Requires Redis ({option}`services.gramps-web.redis`).
        '';
      };

      concurrency = mkOption {
        type = types.ints.positive;
        default = 1;
        description = "Celery worker concurrency.";
      };

      memoryMax = mkOption {
        type = types.str;
        default = "512M";
        description = "systemd MemoryMax for the Celery worker.";
      };
    };

    memoryMax = mkOption {
      type = types.str;
      default = "768M";
      description = "systemd MemoryMax for the web service.";
    };

    oidc = {
      enable = mkEnableOption "OIDC authentication";

      issuer = mkOption {
        type = types.str;
        example = "https://auth.example.com/oauth2/openid/gramps-web";
        description = "OIDC issuer URL.";
      };

      clientId = mkOption {
        type = types.str;
        default = "gramps-web";
        description = "OIDC client ID.";
      };

      clientSecretFile = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "/run/agenix/gramps-web-oidc-secret";
        description = "File containing the OIDC client secret.";
      };

      name = mkOption {
        type = types.str;
        default = "OIDC";
        description = "Display name of the OIDC provider.";
      };

      scopes = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "openid email profile groups";
        description = "OIDC scopes; the API default is `openid email profile`.";
      };

      disableLocalAuth = mkOption {
        type = types.bool;
        default = false;
        description = "Disallow username/password login.";
      };

      autoRedirect = mkOption {
        type = types.bool;
        default = false;
        description = "Automatically redirect to the provider on login.";
      };

      pkce = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = ''
          Whether to use PKCE.  Leave null to let the provider discovery
          document decide; set true for public clients that require PKCE.
        '';
      };

      roleClaim = mkOption {
        type = types.str;
        default = "groups";
        description = "Claim containing the user's groups/roles.";
      };

      groupOwner = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "gramps_admins@auth.example.com";
        description = "Group mapped to the Gramps Web owner role.";
      };

      groupAdmin = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Group mapped to the Gramps Web admin role.";
      };

      groupEditor = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Group mapped to the Gramps Web editor role.";
      };

      groupContributor = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Group mapped to the Gramps Web contributor role.";
      };

      groupMember = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Group mapped to the Gramps Web member role.";
      };

      groupGuest = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Group mapped to the Gramps Web guest role.";
      };
    };

    nginx = {
      enable = mkEnableOption "an nginx virtual host for Gramps Web";

      hostName = mkOption {
        type = types.str;
        default = "gramps.${config.syde.server.baseDomain or "localhost"}";
        description = "Virtual host name.";
      };

      internalOnly = mkOption {
        type = types.bool;
        default = false;
        description = "Restrict the virtual host to internal networks.";
      };
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = !cfg.postgres.familyTree || cfg.postgres.enable;
        message = "services.gramps-web.postgres.familyTree requires services.gramps-web.postgres.enable.";
      }
      {
        assertion = !cfg.oidc.enable || cfg.oidc.issuer != "";
        message = "services.gramps-web.oidc.issuer must be set when OIDC is enabled.";
      }
    ];

    users.users.${cfg.user} = {
      isSystemUser = true;
      inherit (cfg) group;
      home = cfg.dataDir;
      createHome = false;
    };
    users.groups.${cfg.group} = { };

    services = {
      redis.servers.gramps-web = mkIf (cfg.celery.enable && cfg.redis.createLocally) {
        enable = true;
        inherit (cfg) user group;
        port = 0;
        unixSocket = "/run/redis-gramps-web/redis.sock";
      };

      postgresql = mkIf (cfg.postgres.enable && cfg.postgres.createLocally) {
        enable = true;
        ensureDatabases = postgresDatabases;
        ensureUsers = [ { name = cfg.postgres.user; } ];
      };

      nginx = mkIf cfg.nginx.enable {
        upstreams.gramps-web.servers."${cfg.host}:${toString cfg.port}" = { };
        virtualHosts.${cfg.nginx.hostName}.locations."/" = {
          proxyPass = "http://gramps-web";
          proxyWebsockets = true;
          internalOnly = cfg.nginx.internalOnly;
        };
      };
    };
    systemd = {
      tmpfiles.rules = [
        "d ${cfg.dataDir} 0750 ${cfg.user} ${cfg.group} -"
        "d ${cfg.dataDir}/data 0750 ${cfg.user} ${cfg.group} -"
        "d ${cfg.dataDir}/media 0750 ${cfg.user} ${cfg.group} -"
        "d ${cfg.dataDir}/indexdir 0750 ${cfg.user} ${cfg.group} -"
        "d ${cfg.dataDir}/backups 0750 ${cfg.user} ${cfg.group} -"
        "d ${cfg.dataDir}/cache 0750 ${cfg.user} ${cfg.group} -"
        "d ${cfg.dataDir}/cache/thumbnails 0750 ${cfg.user} ${cfg.group} -"
        "d ${cfg.dataDir}/cache/request_cache 0750 ${cfg.user} ${cfg.group} -"
        "d ${cfg.dataDir}/cache/persistent_cache 0750 ${cfg.user} ${cfg.group} -"
        "d ${cfg.dataDir}/cache/reports 0750 ${cfg.user} ${cfg.group} -"
        "d ${cfg.dataDir}/cache/export 0750 ${cfg.user} ${cfg.group} -"
        "d ${cfg.dataDir}/tmp 0750 ${cfg.user} ${cfg.group} -"
        "d ${cfg.dataDir}/gramps 0750 ${cfg.user} ${cfg.group} -"
        "d ${cfg.dataDir}/gramps/gramps60 0750 ${cfg.user} ${cfg.group} -"
        "d ${cfg.dataDir}/gramps/grampsdb 0750 ${cfg.user} ${cfg.group} -"
        # Symlink the whole plugin directory: Gramps' os.walk() does not follow
        # symlinked subdirectories, so per-addon symlinks would be ignored.
        "L+ ${cfg.dataDir}/gramps/gramps60/plugins - - - - ${addons}/plugins"
      ];

      # ensureDatabases creates databases owned by the postgres superuser.  The
      # service role only needs ownership (not superuser rights), so hand the
      # databases over once after the cluster is up.
      services = {
        gramps-web-postgres = mkIf (cfg.postgres.enable && cfg.postgres.createLocally) {
          description = "Gramps Web PostgreSQL role and database ownership";
          after = [
            "postgresql.service"
            "postgresql-setup.service"
          ];
          requires = [ "postgresql.service" ];
          before = [ "gramps-web.service" ] ++ lib.optional cfg.celery.enable "gramps-web-celery.service";
          wantedBy = [ "multi-user.target" ];
          serviceConfig = {
            Type = "oneshot";
            User = "postgres";
            RemainAfterExit = true;
          };
          script = ''
            # services.postgresql.ensureUsers/ensureDatabases only run when
            # PostgreSQL setup is (re)started; create the role and databases
            # idempotently here as well so a normal system switch is enough.
            ${config.services.postgresql.package}/bin/psql -tAc "SELECT 1 FROM pg_roles WHERE rolname='${cfg.postgres.user}'" \
              | ${pkgs.gnugrep}/bin/grep -q 1 \
              || ${config.services.postgresql.package}/bin/psql -tAc 'CREATE ROLE "${cfg.postgres.user}" LOGIN'

            ${concatMapStringsSep "\n" (db: ''
              ${config.services.postgresql.package}/bin/psql -tAc "SELECT 1 FROM pg_database WHERE datname='${db}'" \
                | ${pkgs.gnugrep}/bin/grep -q 1 \
                || ${config.services.postgresql.package}/bin/psql -tAc 'CREATE DATABASE "${db}" OWNER "${cfg.postgres.user}"'
              ${config.services.postgresql.package}/bin/psql -tAc 'ALTER DATABASE "${db}" OWNER TO "${cfg.postgres.user}"' || true
            '') postgresDatabases}
          '';
        };

        gramps-web = {
          description = "Gramps Web";
          after = [
            "network.target"
          ]
          ++ lib.optional (cfg.postgres.enable && cfg.postgres.createLocally) "gramps-web-postgres.service";
          wants =
            lib.optional (cfg.postgres.enable && cfg.postgres.createLocally) "gramps-web-postgres.service"
            ++ lib.optional (cfg.celery.enable && cfg.redis.createLocally) "redis-gramps-web.service";
          wantedBy = [ "multi-user.target" ];
          path = [ pkgs.coreutils ] ++ runtimePkgs;
          environment = serviceEnv;
          script = ''
            ${secretsScript}
            (cd ${migrationsDir} && ${pythonEnv}/bin/python -m gramps_webapi user migrate)
            cd ${cfg.dataDir}
            exec ${pythonEnv}/bin/gunicorn \
              -w ${toString cfg.workers} \
              -b ${cfg.host}:${toString cfg.port} \
              --timeout 120 \
              --limit-request-line 8190 \
              gramps_webapi.wsgi:app
          '';
          serviceConfig = commonServiceConfig // {
            Type = "simple";
            MemoryMax = cfg.memoryMax;
          };
        };

        gramps-web-celery = mkIf cfg.celery.enable {
          description = "Gramps Web Celery Worker";
          after = [
            "network.target"
          ]
          ++ lib.optional (cfg.postgres.enable && cfg.postgres.createLocally) "gramps-web-postgres.service";
          wants =
            lib.optional (cfg.postgres.enable && cfg.postgres.createLocally) "gramps-web-postgres.service"
            ++ lib.optional (cfg.celery.enable && cfg.redis.createLocally) "redis-gramps-web.service";
          wantedBy = [ "multi-user.target" ];
          path = [ pkgs.coreutils ] ++ runtimePkgs;
          environment = serviceEnv;
          script = ''
            ${secretsScript}
            exec ${pythonEnv}/bin/celery \
              -A gramps_webapi.celery \
              worker \
              --loglevel=info \
              --concurrency=${toString cfg.celery.concurrency}
          '';
          serviceConfig = commonServiceConfig // {
            Type = "simple";
            RestartSec = "10s";
            MemoryMax = cfg.celery.memoryMax;
          };
        };
      };
    };
  };
}
