#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
[ $# -eq 1 ] && valid_id "$1" || { echo "Usage: $0 <lab-id>"; exit 2; }
LAB_ID="$1"; REC="$RECORDS/$LAB_ID.env"
[ -f "$REC" ] || die "no record for $LAB_ID"
OWNER="$(field "$REC" OWNER)"; ENVIRONMENT="$(field "$REC" ENVIRONMENT)"
PROFILE="$(field "$REC" PROFILE)"; EXPIRES="$(field "$REC" EXPIRES_AT)"
case "$PROFILE" in
  web)    PORT=80;   CHECK="systemctl is-active nginx" ;;
  php)    PORT=8080; CHECK="systemctl is-active nginx php8.3-fpm" ;;
  devops) PORT=3000; CHECK="systemctl is-active docker && sudo docker compose -f /opt/lab/compose.yml ps --status running -q | grep -q ." ;;
  *) die "unknown profile in record" ;;
esac

ROWS="$(aws ec2 describe-instances \
  --filters "Name=tag:Owner,Values=$OWNER" "Name=tag:Environment,Values=$ENVIRONMENT" Name=instance-state-name,Values=running \
  --query 'Reservations[].Instances[].[InstanceId,PublicIpAddress,Tags[?Key==`Profile`]|[0].Value,Tags[?Key==`ExpiresAt`]|[0].Value]' \
  --output text)"
[ -n "$ROWS" ] || die "no running instances for $LAB_ID"

FAIL=0
while read -r ID IP TAG_PROFILE TAG_EXPIRES; do
  echo "== $ID $IP"
  if [ "$TAG_PROFILE" = "$PROFILE" ] && [ "$TAG_EXPIRES" = "$EXPIRES" ]; then
    echo "PASS tags"; else echo "FAIL tags"; FAIL=1; fi
  if ssh -n -i "$KEY" -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new "ubuntu@$IP" "$CHECK" >/dev/null 2>&1; then
    echo "PASS services"; else echo "FAIL services"; FAIL=1; fi
  PAGE="$(curl -fsS --max-time 10 "http://$IP:$PORT/" || true)"
  OK=1
  for TEXT in "Owner: $OWNER" "Environment: $ENVIRONMENT" "Profile: $PROFILE" "ExpiresAt: $EXPIRES" "Instance: $ID"; do
    grep -qF "$TEXT" <<<"$PAGE" || OK=0
  done
  if [ "$OK" = 1 ]; then echo "PASS page http://$IP:$PORT/"; else echo "FAIL page http://$IP:$PORT/"; FAIL=1; fi
done <<<"$ROWS"
[ "$FAIL" = 0 ] && log "VERIFY success $LAB_ID" || die "VERIFY failed $LAB_ID"
