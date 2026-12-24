#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$ROOT_DIR/apps/parent_app"
APP_LABEL="montfort-bus-tracking"

export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}"
export PATH="$ANDROID_SDK_ROOT/platform-tools:$ANDROID_SDK_ROOT/emulator:$PATH"

BUILD_TYPE="release"
MODE="prod"
EMULATOR_HOST="${FIREBASE_EMULATOR_HOST:-10.0.2.2}"
FIRESTORE_PORT="${FIRESTORE_EMULATOR_PORT:-8080}"
AUTH_PORT="${AUTH_EMULATOR_PORT:-9099}"
SCHOOL_ID="${SCHOOL_ID:-montfort_nagpur}"
INTERVAL_SECONDS="${LOCATION_UPDATE_INTERVAL_SECONDS:-}"
STALE_SECONDS="${STALE_THRESHOLD_SECONDS:-}"
BUILD_NAME=""
BUILD_NUMBER=""
SPLIT_PER_ABI=false
DO_CLEAN=false
DO_INSTALL=false
OUT_DIR=""

usage() {
  cat <<EOF
Build an Android APK for the unified Montfort Bus Tracking app (apps/parent_app).

Usage:
  $(basename "$0") [options]

Build options:
  --release                 Build a release APK (default)
  --debug                   Build a debug APK
  --split-per-abi           Build smaller APKs split per CPU ABI
  --clean                   Run 'flutter clean' and 'flutter pub get' before building
  --build-name <name>       Override versionName (e.g. 1.0.1)
  --build-number <num>      Override versionCode (e.g. 2)
  --out <dir>               Copy built APK(s) into <dir>

App mode options (mutually exclusive):
  --prod                    Build against production Firebase (default)
  --demo                    Build in Demo GPS Mode
  --emulator                Build against Firebase Emulator Suite

Config options:
  --school-id <id>          SCHOOL_ID dart-define (default: montfort_nagpur)
  --emulator-host <host>    FIREBASE_EMULATOR_HOST (default: 10.0.2.2)
  --interval <seconds>      LOCATION_UPDATE_INTERVAL_SECONDS override
  --stale-seconds <seconds> STALE_THRESHOLD_SECONDS override
  --install                 Install built APK to a connected Android device/emulator
  -h, --help                Show this help message

Production environment variables (optional overrides for --prod):
  FIREBASE_API_KEY
  FIREBASE_APP_ID
  FIREBASE_MESSAGING_SENDER_ID
  FIREBASE_PROJECT_ID

Examples:
  ./scripts/build_apk.sh
  ./scripts/build_apk.sh --debug --install
  ./scripts/build_apk.sh --release --split-per-abi --out ./dist
  ./scripts/build_apk.sh --emulator --emulator-host 10.0.2.2
  FIREBASE_API_KEY=... FIREBASE_APP_ID=... FIREBASE_MESSAGING_SENDER_ID=... FIREBASE_PROJECT_ID=... \\
    ./scripts/build_apk.sh --prod --release
EOF
}

require_value() {
  if [ "$#" -lt 2 ] || [ -z "$2" ]; then
    echo "ERROR: Missing value for $1" >&2
    exit 1
  fi
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --release)
      BUILD_TYPE="release"
      shift
      ;;
    --debug)
      BUILD_TYPE="debug"
      shift
      ;;
    --demo)
      MODE="demo"
      shift
      ;;
    --emulator)
      MODE="emulator"
      shift
      ;;
    --prod)
      MODE="prod"
      shift
      ;;
    --split-per-abi)
      SPLIT_PER_ABI=true
      shift
      ;;
    --clean)
      DO_CLEAN=true
      shift
      ;;
    --install)
      DO_INSTALL=true
      shift
      ;;
    --school-id)
      require_value "$1" "${2:-}"
      SCHOOL_ID="$2"
      shift 2
      ;;
    --emulator-host)
      require_value "$1" "${2:-}"
      EMULATOR_HOST="$2"
      shift 2
      ;;
    --interval)
      require_value "$1" "${2:-}"
      INTERVAL_SECONDS="$2"
      shift 2
      ;;
    --stale-seconds)
      require_value "$1" "${2:-}"
      STALE_SECONDS="$2"
      shift 2
      ;;
    --build-name)
      require_value "$1" "${2:-}"
      BUILD_NAME="$2"
      shift 2
      ;;
    --build-number)
      require_value "$1" "${2:-}"
      BUILD_NUMBER="$2"
      shift 2
      ;;
    --out)
      require_value "$1" "${2:-}"
      OUT_DIR="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "ERROR: Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if ! command -v flutter >/dev/null 2>&1; then
  echo "ERROR: Flutter is not installed or not in PATH." >&2
  exit 1
fi

if [ ! -d "$ANDROID_SDK_ROOT" ]; then
  echo "ERROR: Android SDK not found at $ANDROID_SDK_ROOT. Set ANDROID_SDK_ROOT." >&2
  exit 1
fi

if [ ! -d "$APP_DIR" ]; then
  echo "ERROR: App directory not found: $APP_DIR" >&2
  exit 1
fi

DART_DEFINES=(
  "--dart-define=SCHOOL_ID=$SCHOOL_ID"
)

case "$MODE" in
  demo)
    DART_DEFINES+=(
      "--dart-define=DEMO_MODE=true"
      "--dart-define=USE_FIREBASE_EMULATOR=false"
    )
    ;;
  emulator)
    DART_DEFINES+=(
      "--dart-define=DEMO_MODE=false"
      "--dart-define=USE_FIREBASE_EMULATOR=true"
      "--dart-define=FIREBASE_EMULATOR_HOST=$EMULATOR_HOST"
      "--dart-define=FIRESTORE_EMULATOR_PORT=$FIRESTORE_PORT"
      "--dart-define=AUTH_EMULATOR_PORT=$AUTH_PORT"
    )
    ;;
  prod)
    DART_DEFINES+=(
      "--dart-define=DEMO_MODE=false"
      "--dart-define=USE_FIREBASE_EMULATOR=false"
    )
    for var in FIREBASE_API_KEY FIREBASE_APP_ID FIREBASE_MESSAGING_SENDER_ID FIREBASE_PROJECT_ID; do
      if [ -n "${!var:-}" ]; then
        DART_DEFINES+=("--dart-define=${var}=${!var}")
      fi
    done
    ;;
esac

if [ -n "$INTERVAL_SECONDS" ]; then
  DART_DEFINES+=("--dart-define=LOCATION_UPDATE_INTERVAL_SECONDS=$INTERVAL_SECONDS")
fi

if [ -n "$STALE_SECONDS" ]; then
  DART_DEFINES+=("--dart-define=STALE_THRESHOLD_SECONDS=$STALE_SECONDS")
fi

BUILD_ARGS=("build" "apk" "--$BUILD_TYPE")
if [ "$SPLIT_PER_ABI" = true ]; then
  BUILD_ARGS+=("--split-per-abi")
fi
if [ -n "$BUILD_NAME" ]; then
  BUILD_ARGS+=("--build-name=$BUILD_NAME")
fi
if [ -n "$BUILD_NUMBER" ]; then
  BUILD_ARGS+=("--build-number=$BUILD_NUMBER")
fi
BUILD_ARGS+=("${DART_DEFINES[@]}")

echo "==> Building $APP_LABEL ($BUILD_TYPE, mode=$MODE, school=$SCHOOL_ID, split-per-abi=$SPLIT_PER_ABI)"
if [ "$BUILD_TYPE" = "release" ]; then
  echo "    Note: apps/parent_app/android/app/build.gradle.kts currently signs release builds with the debug key."
fi

if [ "$DO_CLEAN" = true ]; then
  echo "==> Cleaning Flutter build artifacts..."
  (cd "$APP_DIR" && flutter clean)
fi

echo "==> Ensuring dependencies are installed..."
(cd "$ROOT_DIR/packages/bus_tracking_core" && flutter pub get)
(cd "$ROOT_DIR/apps/driver_app" && flutter pub get)
(cd "$APP_DIR" && flutter pub get)

echo "==> Running: flutter ${BUILD_ARGS[*]}"
(cd "$APP_DIR" && flutter "${BUILD_ARGS[@]}")

APK_DIR="$APP_DIR/build/app/outputs/flutter-apk"
APKS=()
if [ "$SPLIT_PER_ABI" = true ]; then
  for abi in armeabi-v7a arm64-v8a x86_64; do
    candidate="$APK_DIR/app-${abi}-${BUILD_TYPE}.apk"
    if [ -f "$candidate" ]; then
      APKS+=("$candidate")
    fi
  done
else
  candidate="$APK_DIR/app-${BUILD_TYPE}.apk"
  if [ -f "$candidate" ]; then
    APKS+=("$candidate")
  fi
fi

if [ "${#APKS[@]}" -eq 0 ]; then
  echo "ERROR: Expected APK output not found in $APK_DIR" >&2
  exit 1
fi

echo "==> Build complete!"
for apk in "${APKS[@]}"; do
  size=$(du -h "$apk" | awk '{print $1}')
  echo "    $apk ($size)"
done

if [ -n "$OUT_DIR" ]; then
  mkdir -p "$OUT_DIR"
  echo "==> Copying APK(s) to $OUT_DIR..."
  for apk in "${APKS[@]}"; do
    base="$(basename "$apk")"
    if [ "$SPLIT_PER_ABI" = true ]; then
      dest="$OUT_DIR/${APP_LABEL}-${MODE}-${base#app-}"
    else
      dest="$OUT_DIR/${APP_LABEL}-${MODE}-${BUILD_TYPE}.apk"
    fi
    cp "$apk" "$dest"
    echo "    -> $dest"
  done
fi

if [ "$DO_INSTALL" = true ]; then
  if ! command -v adb >/dev/null 2>&1; then
    echo "ERROR: adb not found. Ensure ANDROID_SDK_ROOT ($ANDROID_SDK_ROOT) is installed." >&2
    exit 1
  fi
  DEVICE_ARGS=()
  if [ -n "${ANDROID_SERIAL:-}" ]; then
    DEVICE_ARGS=("-s" "$ANDROID_SERIAL")
    DEVICE_ID="$ANDROID_SERIAL"
  else
    DEVICE_COUNT=$(adb devices | awk 'NR>1 && $2=="device"{count++} END{print count+0}')
    if [ "$DEVICE_COUNT" -eq 0 ]; then
      echo "ERROR: No connected Android device or emulator found for --install." >&2
      exit 1
    elif [ "$DEVICE_COUNT" -gt 1 ]; then
      echo "ERROR: Multiple Android devices connected. Set ANDROID_SERIAL to choose one." >&2
      adb devices >&2
      exit 1
    fi
    DEVICE_ID=$(adb devices | awk 'NR>1 && $2=="device"{print $1}' | head -n 1)
    DEVICE_ARGS=("-s" "$DEVICE_ID")
  fi
  INSTALL_APK="${APKS[0]}"
  if [ "$SPLIT_PER_ABI" = true ]; then
    DEVICE_ABI=$(adb "${DEVICE_ARGS[@]}" shell getprop ro.product.cpu.abi | tr -d '\r')
    MATCH="$APK_DIR/app-${DEVICE_ABI}-${BUILD_TYPE}.apk"
    if [ -f "$MATCH" ]; then
      INSTALL_APK="$MATCH"
    else
      echo "ERROR: No APK built matching device ABI '$DEVICE_ABI' in $APK_DIR" >&2
      exit 1
    fi
  fi
  echo "==> Installing $INSTALL_APK onto $DEVICE_ID..."
  adb "${DEVICE_ARGS[@]}" install -r "$INSTALL_APK"
else
  echo "==> To install onto a connected Android device/emulator:"
  echo "    adb install -r \"${APKS[0]}\""
fi
