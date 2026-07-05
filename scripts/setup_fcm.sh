#!/usr/bin/env bash
# MentorHer — Firebase Cloud Messaging setup
#
# Prerequisites:
#   - npx -y firebase-tools@latest login
#   - dart pub global activate flutterfire_cli
#   - PATH includes ~/.pub-cache/bin
#
# If GCP project quota is exceeded, delete unused Firebase projects first:
#   https://console.firebase.google.com/ → Project settings → General → Delete project
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ID="${FIREBASE_PROJECT_ID:-mentorher-eyg}"
ANDROID_PACKAGE="org.educateyounggirls.mentorher"
BACKEND_SECRETS_DIR="${BACKEND_SECRETS_DIR:-$ROOT/../Mentor-Her--Backend/secrets}"

echo "==> MentorHer FCM setup (project: $PROJECT_ID)"
echo

if ! npx -y firebase-tools@latest login:list 2>/dev/null | grep -q "Logged in"; then
  echo "Run: npx -y firebase-tools@latest login"
  exit 1
fi

echo "Current Firebase projects:"
npx -y firebase-tools@latest projects:list
echo

if ! npx -y firebase-tools@latest projects:list 2>/dev/null | grep -q "$PROJECT_ID"; then
  echo "Creating Firebase project '$PROJECT_ID'..."
  npx -y firebase-tools@latest projects:create "$PROJECT_ID" --display-name "MentorHer EYG"
  echo "Waiting for project provisioning..."
  sleep 15
  npx -y firebase-tools@latest apps:create ANDROID "$ANDROID_PACKAGE" --project "$PROJECT_ID" || true
fi

echo "==> FlutterFire configure (Android)"
cd "$ROOT"
export PATH="$PATH:$HOME/.pub-cache/bin"
flutterfire configure \
  --project="$PROJECT_ID" \
  --platforms=android \
  --android-package-name="$ANDROID_PACKAGE" \
  --yes \
  --overwrite-firebase-options

if [[ ! -f android/app/google-services.json ]]; then
  echo "ERROR: google-services.json not found after configure."
  exit 1
fi

echo
echo "==> Backend service account (FCM server key)"
mkdir -p "$BACKEND_SECRETS_DIR"
KEY_FILE="$BACKEND_SECRETS_DIR/firebase-service-account.json"
echo "Download a service account key from:"
echo "  https://console.firebase.google.com/project/$PROJECT_ID/settings/serviceaccounts/adminsdk"
echo "Save it as: $KEY_FILE"
echo
echo "Then add to Mentor-Her--Backend/.env:"
echo "  FIREBASE_CREDENTIALS_FILE=/app/secrets/firebase-service-account.json"
echo
echo "For Docker, mount secrets in docker-compose.yml:"
echo "  - ./secrets:/app/secrets:ro"
echo
echo "Done. Rebuild the app: flutter run --flavor dev"
