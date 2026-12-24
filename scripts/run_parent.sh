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

echo "==> Launching unified Montfort Bus Tracking app on $DEVICE_ID..."
cd "$ROOT_DIR/apps/parent_app"
flutter run -d "$DEVICE_ID" --dart-define=DEMO_MODE=true "$@"
