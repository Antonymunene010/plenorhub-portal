#!/bin/bash
set -e

# Build and deploy PlenorHub merchant and admin portals

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

echo "=== Building Merchant Portal ==="
flutter build web --release \
  --dart-define=APP_MODE=merchant \
  --output=build/web-merchant

echo ""
echo "=== Building Admin Portal ==="
flutter build web --release \
  --dart-define=APP_MODE=admin \
  --output=build/web-admin

echo ""
echo "=== Deploying Merchant Portal ==="
firebase deploy --only hosting:merchant

echo ""
echo "=== Deploying Admin Portal ==="
firebase deploy --only hosting:admin

echo ""
echo "Done. Both portals deployed."
