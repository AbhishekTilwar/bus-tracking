#!/usr/bin/env bash
set -euo pipefail

export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}"
export PATH="$ANDROID_SDK_ROOT/platform-tools:$ANDROID_SDK_ROOT/emulator:$PATH"

if ! command -v adb >/dev/null 2>&1 || ! command -v emulator >/dev/null 2>&1; then
  echo "ERROR: adb or emulator not found. Ensure ANDROID_SDK_ROOT ($ANDROID_SDK_ROOT) is installed." >&2
  exit 1
fi

RUNNING=$(adb devices | awk '/emulator-[0-9]+[[:space:]]+device/{print $1}' | head -n 1 || true)
if [ -n "$RUNNING" ]; then
  echo "==> Android emulator already running: $RUNNING"
  exit 0
fi

AVD=$(emulator -list-avds | head -n 1 || true)
if [ -z "$AVD" ]; then
  echo "ERROR: No Android Virtual Devices (AVDs) found. Create one in Android Studio Device Manager." >&2
  exit 1
fi

echo "==> Starting Android emulator: $AVD"
nohup emulator -avd "$AVD" -no-snapshot-load >/tmp/montfort_emulator.log 2>&1 &

echo "==> Waiting for Android device to boot..."
adb wait-for-device
BOOTED=""
for _ in $(seq 1 90); do
  BOOTED=$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)
  if [ "$BOOTED" = "1" ]; then
    echo "==> Emulator booted and ready!"
    exit 0
  fi
  sleep 2
done

echo "ERROR: Timed out waiting for Android emulator to finish booting." >&2
exit 1
