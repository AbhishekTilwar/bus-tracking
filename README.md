# Montfort School Nagpur — School Bus Tracking System

A production-ready Flutter monorepo MVP for live school bus tracking at **Montfort School Nagpur**, built with Flutter, Firebase Auth, Cloud Firestore, Firebase Cloud Messaging, OpenStreetMap (`flutter_map`), Geolocator, and Android Foreground Service.

## Monorepo Structure 
 
```
.
├── packages/
│   └── bus_tracking_core/   # Shared models, Firestore repositories, theme, Montfort crest/splash, demo route
├── apps/
│   ├── parent_app/          # Unified Montfort Bus Tracking app (Parent + Driver role access)
│   └── driver_app/          # Shared driver controller/service package used by the unified app
├── firebase/
│   ├── firebase.json        # Firebase Emulator Suite config (Auth, Firestore, UI)
│   ├── firestore.rules      # School-scoped, role-enforced Firestore security rules
│   └── firestore.indexes.json
└── scripts/
    ├── setup.sh             # Validate Flutter, Android SDK, project structure & install deps
    ├── start_emulator.sh    # Detect & boot an Android AVD
    ├── run_parent.sh        # Launch unified app on Android emulator
    ├── run_demo.sh          # Launch unified app in simulated GPS Demo Mode
    ├── build_apk.sh         # Build debug/release APK (demo, emulator, or production mode)
    └── test_all.sh          # Format, analyze, unit/widget tests, and emulator integration tests
```

## Quick Start

1. **Setup & install dependencies:**
   ```bash
   ./scripts/setup.sh
   ```
2. **Run all formatting, static analysis, and tests:**
   ```bash
   ./scripts/test_all.sh
   ```
3. **Run Demo Mode on Android Emulator (no physical GPS required):**
   ```bash
   ./scripts/run_demo.sh
   ```
4. **Run the unified app on Android Emulator:**
   ```bash
   ./scripts/run_parent.sh
   ```

## Firebase & Emulator Configuration

- **Firestore Schema:**
  - `schools/{schoolId}`
  - `schools/{schoolId}/buses/{busId}` (`busNumber`, `driverId`, `isActive`, `schoolId`)
  - `schools/{schoolId}/drivers/{driverId}`
  - `schools/{schoolId}/parents/{parentId}`
  - `schools/{schoolId}/children/{childId}`
  - `schools/{schoolId}/live_locations/{busId}` (`latitude`, `longitude`, `speed`, `heading`, `updatedAt`, `tripStatus`, `driverId`) — **always overwritten in-place**; no historical coordinates stored.
- **Start Firebase Emulator Suite:**
  ```bash
  cd firebase && firebase emulators:start
  ```
- **Run with Firebase Emulator:**
  ```bash
  flutter run \
    --dart-define=DEMO_MODE=false \
    --dart-define=USE_FIREBASE_EMULATOR=true \
    --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2 \
    --dart-define=LOCATION_UPDATE_INTERVAL_SECONDS=5
  ```
- **Production Firebase Configuration:** Pass `--dart-define=DEMO_MODE=false`, `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`, and `FIREBASE_PROJECT_ID` at build time. Never commit private service account credentials.

## Release APK & Installation

Build the APK with:
```bash
./scripts/build_apk.sh                      # Release APK (Demo GPS Mode)
./scripts/build_apk.sh --debug --install    # Debug APK and install via adb
./scripts/build_apk.sh --help               # All build modes and options
```

The release APK is generated at:
- `apps/parent_app/build/app/outputs/flutter-apk/app-release.apk`

Install onto a connected Android device or emulator:
```bash
adb install -r apps/parent_app/build/app/outputs/flutter-apk/app-release.apk
```
