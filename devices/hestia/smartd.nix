{
  config,
  pkgs,
  ...
}:

let
  smartSnapshot = pkgs.writeShellScript "smart-snapshot" ''
    set -u

    smartctl=${pkgs.smartmontools}/sbin/smartctl

    "$smartctl" --scan | awk '{ print $1 }' | while read -r dev; do
      case "$dev" in
        /dev/nvme*)
          serial=$("$smartctl" -i "$dev" 2>/dev/null | awk -F': *' '/Serial Number:/ { print $2; exit }')
          "$smartctl" -A "$dev" 2>/dev/null | awk -v dev="$dev" -v serial="$serial" -F': *' '/^(Power Cycles|Unsafe Shutdowns|Media and Data Integrity Errors|Percentage Used):/ { name = $1; gsub(/ /, "_", name); printf "smart-snapshot dev=%s serial=%s %s=%s\n", dev, serial, name, $2 }'
          ;;
        *)
          # -n standby,q keeps idle disks from being spun up just to be sampled.
          serial=$("$smartctl" -n standby,q -i "$dev" 2>/dev/null | awk -F': *' '/Serial Number:/ { print $2; exit }')
          "$smartctl" -n standby,q -A "$dev" 2>/dev/null | awk -v dev="$dev" -v serial="$serial" '$2 ~ /^(Power_Cycle_Count|Power-Off_Retract_Count|Start_Stop_Count|Reallocated_Sector_Ct|UDMA_CRC_Error_Count|Temperature_Celsius)$/ { printf "smart-snapshot dev=%s serial=%s %s=%s\n", dev, serial, $2, $10 }'
          ;;
      esac
    done
  '';
in
{
  services.smartd = {
    enable = true;
    defaults.autodetected = "-a -o on -S on -s (S/../.././02|L/../../6/03) -n standby,q";
    notifications = {
      wall = {
        enable = true;
      };
      mail = {
        enable = true;
        sender = config.syde.email.fromAddress;
        recipient = config.syde.email.toAddress;
      };
    };
  };

  # Periodic SMART counter snapshot. Per-boot deltas of power-cycle and
  # unsafe-shutdown counters distinguish a hard power loss from a hang.
  systemd.services.smart-snapshot = {
    description = "Snapshot SMART power-loss counters";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = smartSnapshot;
    };
  };

  systemd.timers.smart-snapshot = {
    description = "Hourly SMART counter snapshot";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      Unit = "smart-snapshot.service";
      OnBootSec = "2min";
      OnUnitActiveSec = "1h";
    };
  };
}
