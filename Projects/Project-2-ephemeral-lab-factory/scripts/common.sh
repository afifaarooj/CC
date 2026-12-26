#!/usr/bin/env bash
# Shared settings for the four lifecycle scripts
set -euo pipefail
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="$ROOT/terraform/environments/lab"
RECORDS="$ROOT/lab-records"
KEY="$HOME/.ssh/project2_lab"
mkdir -p "$RECORDS/done" "$RECORDS/locks"

log() { echo "$(date -u +%FT%TZ) $*" | tee -a "$RECORDS/lifecycle.log"; }
die() { log "ERROR $*"; exit 1; }
valid_id() { [[ "$1" =~ ^[a-z0-9-]+-(dev|test|demo)$ ]]; }
valid_time() { [[ "$1" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$ ]] && date -u -d "$1" +%s >/dev/null 2>&1; }
field() { sed -n "s/^$2=//p" "$1" | head -n 1; }
tfl() { local ws="$1"; shift; TF_WORKSPACE="$ws" terraform -chdir="$TF_DIR" "$@"; }
lock_lab() { exec 9>"$RECORDS/locks/$1.lock"; flock -n 9; }
