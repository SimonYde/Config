{
  pkgs,
  config,
  lib,
  ...
}:
let
  cfg = config.services.postgresql;
in
{
  config = lib.mkIf cfg.enable {
    services = {
      postgresql = {
        enableJIT = true;
        package = pkgs.postgresql_18;
        settings.shared_preload_libraries = "pg_stat_statements";
      };

      prometheus.exporters.postgres = {
        enable = true;
        port = 9003;
        runAsLocalSuperUser = true;
        extraFlags = [
          # --auto-discover-databases is deprecated and duplicates metrics for
          # the primary database in postgres_exporter 0.21.0, causing /metrics
          # to return HTTP 500. Server-scoped metrics already cover all
          # databases, and pgscv collects per-database/table metrics.
          "--collector.long_running_transactions"
          "--collector.stat_activity_autovacuum"
          "--collector.stat_statements"
        ];
      };

      pgscv = {
        enable = true;
        logLevel = "info";
        settings.services.postgres = {
          service_type = "postgres";
          conninfo = "postgres://";
        };
      };

      alloy.scrape = {
        pgscv.port = 9890;
        postgres.port = config.services.prometheus.exporters.postgres.port;
      };
    };

    # PostgreSQL 18 ships pg_stat_statements 1.12 with wal_buffers_full, which
    # pgscv's statements collector requires. Existing databases may still have
    # an older extension version (or none at all), so ensure it is installed
    # and updated from the postgres database after startup.
    systemd.services.postgresql-setup.script = lib.mkAfter ''
      psql -d postgres -v ON_ERROR_STOP=1 <<'SQL'
        CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
        ALTER EXTENSION pg_stat_statements UPDATE;
      SQL
    '';
  };
}
