#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}"
export PATH="$ANDROID_SDK_ROOT/platform-tools:$ANDROID_SDK_ROOT/emulator:$PATH"

echo "==> Checking Flutter installation..."
if ! command -v flutter >/dev/null 2>&1; then
  echo "ERROR: Flutter is not installed or not in PATH." >&2
  exit 1
fi
flutter --version

echo "==> Checking Android SDK..."
if [ ! -d "$ANDROID_SDK_ROOT" ]; then
  echo "ERROR: Android SDK not found at $ANDROID_SDK_ROOT. Set ANDROID_SDK_ROOT." >&2
  exit 1
fi
echo "Android SDK found at: $ANDROID_SDK_ROOT"

echo "==> Validating project structure..."
for dir in packages/bus_tracking_core apps/parent_app apps/driver_app firebase; do
  if [ ! -d "$ROOT_DIR/$dir" ]; then
    echo "ERROR: Missing expected directory: $dir" >&2
    exit 1
  fi
done

echo "==> Installing dependencies..."
(cd "$ROOT_DIR/packages/bus_tracking_core" && flutter pub get)
(cd "$ROOT_DIR/apps/driver_app" && flutter pub get)
(cd "$ROOT_DIR/apps/parent_app" && flutter pub get)

echo "==> Setup complete!"
