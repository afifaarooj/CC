#!/usr/bin/env bash
# Run by cron every minute on the controller
source "$(dirname "$0")/common.sh"
shopt -s nullglob
NOW="$(date -u +%s)"
for REC in "$RECORDS"/*.env; do
  LAB_ID="$(basename "$REC" .env)"
  EXPIRES="$(field "$REC" EXPIRES_AT)"
  if ! valid_id "$LAB_ID" || ! valid_time "$EXPIRES"; then
    log "SKIP $LAB_ID: missing or invalid expiry data"
    continue
  fi
  if [ "$NOW" -ge "$(date -u -d "$EXPIRES" +%s)" ]; then
    "$ROOT/scripts/destroy-lab.sh" "$LAB_ID" --scheduled || true
  fi
done
