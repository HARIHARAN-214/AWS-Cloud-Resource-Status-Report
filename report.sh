#!/usr/bin/env bash
# report.sh - EC2 status report -> Markdown file in reports/ -> copy to S3
# Usage: INSTANCE_ID=i-xxxx REPORT_BUCKET=my-bucket ./report.sh
set -euo pipefail

: "${INSTANCE_ID:?Set INSTANCE_ID (e.g. i-0abc123...)}"
: "${REPORT_BUCKET:?Set REPORT_BUCKET (S3 bucket name)}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPORT_DIR="$SCRIPT_DIR/reports"
mkdir -p "$REPORT_DIR"

TIMESTAMP="$(date -u +%Y%m%d-%H%M%S)"
REPORT_FILE="$REPORT_DIR/ec2-report-${TIMESTAMP}.md"

# --- 1. Instance details (describe-instances) ---
read -r NAME TYPE STATE AZ PUBLIC_IP LAUNCH_TIME < <(
  aws ec2 describe-instances \
    --instance-ids "$INSTANCE_ID" \
    --query "Reservations[0].Instances[0].[
      (Tags[?Key=='Name'].Value | [0]) || 'unnamed',
      InstanceType,
      State.Name,
      Placement.AvailabilityZone,
      PublicIpAddress || 'N/A',
      LaunchTime]" \
    --output text | tr '\t' ' '
)

# --- 2. Health checks (describe-instance-status) ---
# --include-all-instances so stopped instances still return a row
read -r INSTANCE_CHECK SYSTEM_CHECK < <(
  aws ec2 describe-instance-status \
    --instance-ids "$INSTANCE_ID" \
    --include-all-instances \
    --query "InstanceStatuses[0].[InstanceStatus.Status, SystemStatus.Status]" \
    --output text | tr '\t' ' '
)
INSTANCE_CHECK="${INSTANCE_CHECK:-unknown}"
SYSTEM_CHECK="${SYSTEM_CHECK:-unknown}"

# --- 3. Write Markdown report ---
cat > "$REPORT_FILE" << MD
# EC2 Status Report

**Generated (UTC):** $(date -u +"%Y-%m-%d %H:%M:%S")

## Instance Details

| Field | Value |
|-------|-------|
| Instance ID | \`$INSTANCE_ID\` |
| Name | $NAME |
| Type | $TYPE |
| State | $STATE |
| Availability Zone | $AZ |
| Public IP | $PUBLIC_IP |
| Launch Time | $LAUNCH_TIME |

## Health Checks

| Check | Status |
|-------|--------|
| Instance status | $INSTANCE_CHECK |
| System status | $SYSTEM_CHECK |
MD

echo "Report written: $REPORT_FILE"

# --- 4. Upload to S3 ---
aws s3 cp "$REPORT_FILE" "s3://${REPORT_BUCKET}/reports/$(basename "$REPORT_FILE")"
echo "Uploaded to s3://${REPORT_BUCKET}/reports/$(basename "$REPORT_FILE")"
