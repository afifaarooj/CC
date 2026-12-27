#!/usr/bin/env bash
# Usage: ./health-check.sh WEB1_IP WEB2_IP WEB3_IP
set -u
LOG="$HOME/backend-health.log"
[ "$#" -eq 3 ] || { echo "Usage: $0 WEB1_IP WEB2_IP WEB3_IP"; exit 1; }
declare -A last
log() { echo "$(date '+%F %T') $*" | tee -a "$LOG"; }
while true; do
  n=1
  for ip in "$@"; do
    name="web-$n"
    if curl -fsS --max-time 5 -o /dev/null "http://$ip/"; then
      [ "${last[$name]:-UP}" = DOWN ] && log "RECOVERED $name ($ip)"
      log "OK $name ($ip)"
      last[$name]=UP
    else
      log "ALERT $name ($ip) is DOWN"
      last[$name]=DOWN
    fi
    n=$((n+1))
  done
  sleep 30
done
