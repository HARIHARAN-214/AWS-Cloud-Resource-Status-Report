#!/usr/bin/env bash
# setup.sh - one-time project setup
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

mkdir -p .github/workflows reports
chmod +x report.sh

command -v aws >/dev/null || { echo "AWS CLI not found. Install it first."; exit 1; }
aws sts get-caller-identity >/dev/null || { echo "AWS credentials not configured. Run: aws configure"; exit 1; }

echo "Setup complete. Run: INSTANCE_ID=i-xxxx REPORT_BUCKET=your-bucket ./report.sh"
