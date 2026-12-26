#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
[ $# -ge 1 ] && valid_id "$1" || { echo "Usage: $0 <lab-id> [--scheduled]"; exit 2; }
LAB_ID="$1"; MODE="${2:-manual}"; REC="$RECORDS/$LAB_ID.env"
lock_lab "$LAB_ID" || { log "SKIP $LAB_ID: another operation is running"; exit 0; }
[ -f "$REC" ] || die "SKIP $LAB_ID: no record"

OWNER="$(field "$REC" OWNER)"; ENVIRONMENT="$(field "$REC" ENVIRONMENT)"
EXPIRES="$(field "$REC" EXPIRES_AT)"; WS="$(field "$REC" WORKSPACE)"
VARS="$TF_DIR/labs/$LAB_ID.tfvars"

# The record, the workspace and the variable file must all describe the same lab
[ "$(field "$REC" LAB_ID)" = "$LAB_ID" ] && [ "$WS" = "$LAB_ID" ] && [ "$OWNER-$ENVIRONMENT" = "$LAB_ID" ] \
  || die "SKIP $LAB_ID: inconsistent record"
valid_time "$EXPIRES" || die "SKIP $LAB_ID: missing or invalid expiry"
grep -qE "^expires_at[[:space:]]*=[[:space:]]*\"$EXPIRES\"" "$VARS" 2>/dev/null \
  || die "SKIP $LAB_ID: variable file is missing or has a different expiry"
terraform -chdir="$TF_DIR" workspace list | tr -d '* ' | grep -qx "$WS" || die "SKIP $LAB_ID: workspace not found"

if [ "$MODE" = "--scheduled" ]; then
  [ "$(date -u +%s)" -ge "$(date -u -d "$EXPIRES" +%s)" ] || die "SKIP $LAB_ID: not expired yet"
else
  read -r -p "Type $LAB_ID to destroy it: " ANSWER
  [ "$ANSWER" = "$LAB_ID" ] || die "destroy cancelled for $LAB_ID"
fi

# Instance IDs held in this lab's state
STATE_IDS="$(tfl "$WS" show -json | python3 -c '
import json, sys
def walk(m):
    for r in m.get("resources", []):
        if r["type"] == "aws_instance" and r["mode"] == "managed":
            print(r["values"]["id"])
    for c in m.get("child_modules", []):
        walk(c)
walk(json.load(sys.stdin).get("values", {}).get("root_module", {}))')"

# Live AWS instances with this Owner and Environment must be in that state, with the same expiry
LIVE="$(aws ec2 describe-instances \
  --filters "Name=tag:Owner,Values=$OWNER" "Name=tag:Environment,Values=$ENVIRONMENT" Name=instance-state-name,Values=pending,running,stopping,stopped \
  --query 'Reservations[].Instances[].[InstanceId,Tags[?Key==`ExpiresAt`]|[0].Value]' --output text)"
while read -r ID TAG_EXPIRES; do
  [ -n "$ID" ] || continue
  grep -qx "$ID" <<<"$STATE_IDS" || die "SKIP $LAB_ID: instance $ID is not in this state (ambiguous)"
  [ "$TAG_EXPIRES" = "$EXPIRES" ] || die "SKIP $LAB_ID: ExpiresAt tag differs on $ID"
done <<<"$LIVE"

log "DESTROY start $LAB_ID mode=$MODE workspace=$WS"
if tfl "$WS" destroy -input=false -auto-approve -no-color -var-file="labs/$LAB_ID.tfvars" >>"$RECORDS/$LAB_ID-destroy.log" 2>&1; then
  mv "$REC" "$RECORDS/done/$LAB_ID-$(date -u +%Y%m%dT%H%M%SZ).env"
  log "DESTROY success $LAB_ID"
else
  die "DESTROY failed $LAB_ID, see lab-records/$LAB_ID-destroy.log"
fi
