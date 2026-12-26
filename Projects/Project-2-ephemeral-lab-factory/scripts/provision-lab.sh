#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
[ $# -ge 4 ] || { echo "Usage: $0 <owner> <dev|test|demo> <web|php|devops> <ExpiresAt-UTC> [count 1-3]"; exit 2; }
OWNER="$1"; ENVIRONMENT="$2"; PROFILE="$3"; EXPIRES="$4"; COUNT="${5:-1}"
LAB_ID="$OWNER-$ENVIRONMENT"

valid_id "$LAB_ID" || die "invalid owner or environment: $LAB_ID"
[[ "$PROFILE" =~ ^(web|php|devops)$ ]] || die "profile must be web, php or devops"
[[ "$COUNT" =~ ^[123]$ ]] || die "count must be 1, 2 or 3"
valid_time "$EXPIRES" || die "ExpiresAt must look like 2027-01-10T12:00:00Z"
[ "$(date -u -d "$EXPIRES" +%s)" -gt "$(date -u +%s)" ] || die "ExpiresAt must be in the future"
lock_lab "$LAB_ID" || die "$LAB_ID is busy"

MYIP="$(curl -fsS --max-time 15 https://checkip.amazonaws.com)"
mkdir -p "$TF_DIR/labs"
VARS="$TF_DIR/labs/$LAB_ID.tfvars"
cat > "$VARS" <<VARS_END
owner          = "$OWNER"
environment    = "$ENVIRONMENT"
profile        = "$PROFILE"
expires_at     = "$EXPIRES"
instance_count = $COUNT
admin_cidrs    = ["$MYIP/32"]
client_cidrs   = ["$MYIP/32"]
VARS_END

terraform -chdir="$TF_DIR" init -input=false >/dev/null
if ! terraform -chdir="$TF_DIR" workspace list | tr -d '* ' | grep -qx "$LAB_ID"; then
  terraform -chdir="$TF_DIR" workspace new "$LAB_ID" >/dev/null
fi

# Record first, so that even a half-finished lab is cleaned up at expiry
cat > "$RECORDS/$LAB_ID.env" <<REC_END
LAB_ID=$LAB_ID
OWNER=$OWNER
ENVIRONMENT=$ENVIRONMENT
PROFILE=$PROFILE
EXPIRES_AT=$EXPIRES
WORKSPACE=$LAB_ID
STATE_DIR=$TF_DIR
REC_END

log "PROVISION start $LAB_ID profile=$PROFILE expires=$EXPIRES"
tfl "$LAB_ID" apply -input=false -auto-approve -var-file="labs/$LAB_ID.tfvars"

cd "$ROOT/ansible"
export LAB_OWNER="$OWNER" LAB_ENV="$ENVIRONMENT"
ansible -i inventory/aws_ec2.yml all -m wait_for_connection
ansible -i inventory/aws_ec2.yml all -m raw -a "cloud-init status --wait" || true
ansible-playbook -i inventory/aws_ec2.yml site.yml
log "PROVISION success $LAB_ID"
tfl "$LAB_ID" output instances
