#!/bin/bash
# W515 Noon Lab 20261223: lightweight xHCI/RTL8153 network watchdog
# Only acts if Renesas 0001:01:00.0 logged "HC died" and the r8152 netdev
# has been missing continuously for >= 15 seconds. Normal path: zero action.
set -u
NETDEV="enx<MAC>"
PCIDEV="0001:01:00.0"
LOG="<WORKSPACE>/noon_lab_20261223/xhci_watchdog.log"
LOCK="/run/w515-usb-net-watchdog.lock"
STATE="/run/w515-usb-net-watchdog.cooldown"
INTERVAL=5
MISS_THRESHOLD=15
COOLDOWN=120
MISS_SINCE=0

log() { printf '[%s] %s\n' "$(date '+%F %T')" "$*" >> "$LOG"; }

exec 9>"$LOCK"
flock -n 9 || { echo "already running" >&2; exit 1; }

log "watchdog started pid=$$ netdev=$NETDEV pcidev=$PCIDEV interval=${INTERVAL}s threshold=${MISS_THRESHOLD}s"

while true; do
  if [ -e "/sys/class/net/$NETDEV" ]; then
    MISS_SINCE=0
  else
    now=$(date +%s)
    [ "$MISS_SINCE" -eq 0 ] && MISS_SINCE=$now
    missing=$((now - MISS_SINCE))
    if [ "$missing" -ge "$MISS_THRESHOLD" ]; then
      if journalctl -k -b --no-pager 2>/dev/null | grep -q "$PCIDEV: HC died"; then
        last=$(cat "$STATE" 2>/dev/null || echo 0)
        if [ $((now - last)) -lt "$COOLDOWN" ]; then
          log "HC died detected and netdev missing ${missing}s, but in cooldown (last=$last)"
        else
          log "=== recovery triggered: HC died + netdev missing ${missing}s ==="
          {
            echo "--- date: $(date '+%F %T') ---"
            echo "--- dmesg tail ---"
            dmesg | tail -120
            echo "--- lspci ---"
            lspci -nnk -s "$PCIDEV" 2>&1
            echo "--- lsusb -t ---"
            lsusb -t 2>&1
            echo "--- ip link ---"
            ip -br link 2>&1
            echo "--- sysfs pci/power ---"
            ls -l "/sys/bus/pci/devices/$PCIDEV" 2>&1 | head -20
            cat "/sys/bus/pci/devices/$PCIDEV/power/control" 2>&1
          } >> "$LOG" 2>&1
          echo "$now" > "$STATE"
          log "attempt PCI remove/rescan for $PCIDEV"
          if [ -e "/sys/bus/pci/devices/$PCIDEV/remove" ]; then
            echo 1 > "/sys/bus/pci/devices/$PCIDEV/remove" 2>>"$LOG" || log "pci remove failed"
            sleep 3
            echo 1 > /sys/bus/pci/rescan 2>>"$LOG" || log "pci rescan failed"
            for i in $(seq 1 20); do
              sleep 2
              if [ -e "/sys/class/net/$NETDEV" ]; then
                log "netdev $NETDEV re-appeared after $((i*2))s"
                break
              fi
            done
            if [ -e "/sys/class/net/$NETDEV" ]; then
              nmcli device connect "$NETDEV" >> "$LOG" 2>&1 || nmcli con up "Wired DHCP" >> "$LOG" 2>&1 || true
              log "network reconnect attempted; ip=$(ip -br addr show "$NETDEV" 2>/dev/null | tr '\n' ' ')"
            else
              log "WARN: netdev still missing after PCI reset/rescan"
            fi
          else
            log "pci device $PCIDEV not present in sysfs; skip remove"
          fi
          log "=== recovery attempt finished ==="
          MISS_SINCE=0
        fi
      fi
    fi
  fi
  sleep "$INTERVAL"
done
