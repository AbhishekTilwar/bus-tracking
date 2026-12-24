#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}"
export PATH="$ANDROID_SDK_ROOT/platform-tools:$ANDROID_SDK_ROOT/emulator:$PATH"

echo "==> Formatting Dart code..."
dart format --output=none --set-exit-if-changed \
  "$ROOT_DIR/packages/bus_tracking_core/lib" \
  "$ROOT_DIR/packages/bus_tracking_core/test" \
  "$ROOT_DIR/apps/driver_app/lib" \
  "$ROOT_DIR/apps/driver_app/test" \
  "$ROOT_DIR/apps/parent_app/lib" \
  "$ROOT_DIR/apps/parent_app/test" || dart format \
  "$ROOT_DIR/packages/bus_tracking_core/lib" \
  "$ROOT_DIR/packages/bus_tracking_core/test" \
  "$ROOT_DIR/apps/driver_app/lib" \
  "$ROOT_DIR/apps/driver_app/test" \
  "$ROOT_DIR/apps/parent_app/lib" \
  "$ROOT_DIR/apps/parent_app/test"

echo "==> Running static analysis & unit/widget tests..."
(cd "$ROOT_DIR/packages/bus_tracking_core" && flutter analyze && flutter test)
(cd "$ROOT_DIR/apps/driver_app" && flutter analyze && flutter test)
(cd "$ROOT_DIR/apps/parent_app" && flutter analyze && flutter test)

DEVICE_ID=$(adb devices 2>/dev/null | awk '/emulator-[0-9]+[[:space:]]+device/{print $1}' | head -n 1 || true)
if [ -n "$DEVICE_ID" ]; then
  echo "==> Running integration tests on $DEVICE_ID..."
  (cd "$ROOT_DIR/apps/driver_app" && flutter test integration_test/driver_flow_test.dart -d "$DEVICE_ID")
  (cd "$ROOT_DIR/apps/parent_app" && flutter test integration_test/parent_flow_test.dart -d "$DEVICE_ID")
else
  echo "==> No running Android emulator detected; skipping device integration tests."
fi

echo "==> All checks passed!"
