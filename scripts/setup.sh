#!/usr/bin/env bash
set -euo pipefail

PROJECT_ID="itandi-data"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

echo "==> GCP project: ${PROJECT_ID}"

if ! command -v gcloud &>/dev/null; then
  echo "ERROR: gcloud is not installed. Install Google Cloud SDK first."
  exit 1
fi

gcloud config set project "${PROJECT_ID}"

if [[ ! -f "${HOME}/.config/gcloud/application_default_credentials.json" ]]; then
  echo "==> Application Default Credentials not found."
  echo "    Run: gcloud auth application-default login"
  exit 1
fi

echo "==> Creating Python virtual environment..."
python3 -m venv "${ROOT}/.venv"
source "${ROOT}/.venv/bin/activate"
pip install -q -r "${ROOT}/requirements.txt"

echo "==> Testing BigQuery connection..."
if python "${ROOT}/scripts/query.py" "SELECT 1 AS test"; then
  echo "==> Setup complete. You can run queries with:"
  echo "    source .venv/bin/activate"
  echo "    python scripts/query.py \"SELECT ...\""
else
  echo ""
  echo "ERROR: Connection test failed."
  echo ""
  echo "Try the following:"
  echo "  1. Re-authenticate with your itandi Google account:"
  echo "       gcloud auth application-default login"
  echo "  2. For bq CLI, also run:"
  echo "       gcloud auth login"
  echo "  3. Ensure your account has BigQuery access on ${PROJECT_ID}."
  echo "     If you see 'serviceusage.services.use' errors, ask an admin to grant"
  echo "     the 'Service Usage Consumer' role:"
  echo "       https://console.developers.google.com/iam-admin/iam?project=${PROJECT_ID}"
  exit 1
fi
