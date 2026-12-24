#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}"
export PATH="$ANDROID_SDK_ROOT/platform-tools:$ANDROID_SDK_ROOT/emulator:$PATH"

"$ROOT_DIR/scripts/start_emulator.sh"
DEVICE_ID=$(adb devices | awk '/emulator-[0-9]+[[:space:]]+device/{print $1}' | head -n 1)

if [ -z "$DEVICE_ID" ]; then
  echo "ERROR: No running Android emulator found." >&2
  exit 1
fi

if command -v firebase >/dev/null 2>&1 && [ -f "$ROOT_DIR/firebase/firebase.json" ]; then
  echo "==> Firebase CLI detected (start Firebase Emulator Suite optionally with: cd firebase && firebase emulators:start)"
fi

echo "==> Installing & launching the unified Montfort Bus Tracking app (Demo GPS Mode) on $DEVICE_ID..."
(cd "$ROOT_DIR/apps/parent_app" && flutter build apk --debug --dart-define=DEMO_MODE=true --dart-define=LOCATION_UPDATE_INTERVAL_SECONDS=3)
adb -s "$DEVICE_ID" install -r "$ROOT_DIR/apps/parent_app/build/app/outputs/flutter-apk/app-debug.apk"

adb -s "$DEVICE_ID" shell am start -n com.montfortnagpur.parent_app/.MainActivity

echo "==> Unified demo app launched on $DEVICE_ID. Choose Parent or Driver on the login screen."
