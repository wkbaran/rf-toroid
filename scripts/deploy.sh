#!/usr/bin/env bash
# Deploy the stack (infra/cloudformation.yaml) and upload site/ to it.
#
#   ./scripts/deploy.sh             # stack + site
#   ./scripts/deploy.sh --site      # site only (the usual case after editing the page)
#   ./scripts/deploy.sh --dry-run   # print what would happen, run nothing
#
# Settings come from .env (see .env.example); an exported variable wins over .env.
# Uses whatever AWS credentials the CLI already has (AWS_PROFILE etc.).
set -euo pipefail

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
ENV_FILE="$APP_DIR/.env"

site_only=0 dry_run=0
for arg in "$@"; do
  case "$arg" in
    --site) site_only=1 ;;
    --dry-run) dry_run=1 ;;
    --help|-h) sed -n '2,10p' "$0" | sed 's/^# \?//'; exit 0 ;;
    *) echo "Unrecognized argument: $arg (expected --site, --dry-run or --help)" >&2; exit 2 ;;
  esac
done

# One key out of .env, without sourcing it.
env_file_value() {
  [ -f "$ENV_FILE" ] || return 0
  sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*//p" "$ENV_FILE" | head -n1 | tr -d '\r' \
    | sed -e 's/[[:space:]]*$//' -e 's/^"\(.*\)"$/\1/' -e "s/^'\(.*\)'$/\1/"
}
setting() { local v="${!1-}"; [ -n "$v" ] || v="$(env_file_value "$1")"; printf '%s' "${v:-${2-}}"; }

STACK_NAME="$(setting STACK_NAME rf-toroid)"
REGION="$(setting AWS_REGION us-east-1)"
DOMAIN="$(setting CUSTOM_DOMAIN)"
ZONE="$(setting HOSTED_ZONE_ID)"

if [ -z "$DOMAIN" ] || [ -z "$ZONE" ]; then
  echo "Set CUSTOM_DOMAIN and HOSTED_ZONE_ID (the PUBLIC Route 53 zone) in .env." >&2
  exit 2
fi

echo "Stack $STACK_NAME in $REGION: $DOMAIN (zone $ZONE)"
if [ "$dry_run" -eq 1 ]; then echo "(--dry-run: nothing was deployed)"; exit 0; fi

if [ "$site_only" -eq 0 ]; then
  # First deploy waits on certificate validation and CloudFront: ~5-15 minutes.
  aws cloudformation deploy \
    --region "$REGION" \
    --stack-name "$STACK_NAME" \
    --template-file "$APP_DIR/infra/cloudformation.yaml" \
    --no-fail-on-empty-changeset \
    --parameter-overrides "DomainName=$DOMAIN" "HostedZoneId=$ZONE"
fi

out() {
  aws cloudformation describe-stacks --region "$REGION" --stack-name "$STACK_NAME" \
    --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue" --output text | tr -d '\r'
}
BUCKET="$(out BucketName)"
DIST="$(out DistributionId)"

# Short max-age plus an invalidation: a new version shows up right away,
# and repeat visits within five minutes come from the browser cache.
aws s3 sync "$APP_DIR/site" "s3://$BUCKET/" --delete --region "$REGION" \
  --exclude '.*' --exclude '*~' --cache-control 'public, max-age=300'

# MSYS_NO_PATHCONV stops Git Bash rewriting "/*" into a Windows path.
MSYS_NO_PATHCONV=1 aws cloudfront create-invalidation --distribution-id "$DIST" --paths '/*' \
  --query 'Invalidation.Id' --output text >/dev/null

echo "Deployed: $(out SiteUrl)"
