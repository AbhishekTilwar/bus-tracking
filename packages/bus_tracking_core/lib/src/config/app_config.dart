import 'package:firebase_core/firebase_core.dart';

class AppConfig {
  const AppConfig({
    required this.demoMode,
    required this.useFirebaseEmulator,
    required this.emulatorHost,
    required this.firestoreEmulatorPort,
    required this.authEmulatorPort,
    required this.locationUpdateIntervalSeconds,
    required this.staleThresholdSeconds,
    required this.defaultSchoolId,
    required this.firebaseApiKey,
    required this.firebaseAppId,
    required this.firebaseMessagingSenderId,
    required this.firebaseProjectId,
  });

  final bool demoMode;
  final bool useFirebaseEmulator;
  final String emulatorHost;
  final int firestoreEmulatorPort;
  final int authEmulatorPort;
  final int locationUpdateIntervalSeconds;
  final int staleThresholdSeconds;
  final String defaultSchoolId;
  final String firebaseApiKey;
  final String firebaseAppId;
  final String firebaseMessagingSenderId;
  final String firebaseProjectId;

  static const String schoolName = 'Montfort School Nagpur';
  static const String schoolShortName = 'Montfort Nagpur';

  Duration get locationUpdateInterval =>
      Duration(seconds: locationUpdateIntervalSeconds);

  Duration get staleThreshold => Duration(seconds: staleThresholdSeconds);

  FirebaseOptions get firebaseOptions => FirebaseOptions(
    apiKey: firebaseApiKey,
    appId: firebaseAppId,
    messagingSenderId: firebaseMessagingSenderId,
    projectId: firebaseProjectId,
  );

  factory AppConfig.fromEnvironment() {
    const demoMode = bool.fromEnvironment('DEMO_MODE', defaultValue: false);
    const useEmulator = bool.fromEnvironment(
      'USE_FIREBASE_EMULATOR',
      defaultValue: false,
    );
    const emulatorHost = String.fromEnvironment(
      'FIREBASE_EMULATOR_HOST',
      defaultValue: '10.0.2.2',
    );
    const firestorePort = int.fromEnvironment(
      'FIRESTORE_EMULATOR_PORT',
      defaultValue: 8080,
    );
    const authPort = int.fromEnvironment(
      'AUTH_EMULATOR_PORT',
      defaultValue: 9099,
    );
    const defaultInterval = demoMode || useEmulator ? 4 : 30;
    const intervalSeconds = int.fromEnvironment(
      'LOCATION_UPDATE_INTERVAL_SECONDS',
      defaultValue: defaultInterval,
    );
    const staleSeconds = int.fromEnvironment(
      'STALE_THRESHOLD_SECONDS',
      defaultValue: 180,
    );
    const schoolId = String.fromEnvironment(
      'SCHOOL_ID',
      defaultValue: 'montfort_nagpur',
    );
    const apiKey = String.fromEnvironment(
      'FIREBASE_API_KEY',
      defaultValue: 'AIzaSyAg9EHChh9wa0PMty5sT3wa2QX4bxfQVho',
    );
    const appId = String.fromEnvironment(
      'FIREBASE_APP_ID',
      defaultValue: '1:106748719284:android:d88fb96dd6c3df4205e7e1',
    );
    const senderId = String.fromEnvironment(
      'FIREBASE_MESSAGING_SENDER_ID',
      defaultValue: '106748719284',
    );
    const projectId = String.fromEnvironment(
      'FIREBASE_PROJECT_ID',
      defaultValue: 'bus-tracking-app-baaeb',
    );

    return AppConfig(
      demoMode: demoMode,
      useFirebaseEmulator: useEmulator,
      emulatorHost: emulatorHost,
      firestoreEmulatorPort: firestorePort,
      authEmulatorPort: authPort,
      locationUpdateIntervalSeconds: intervalSeconds,
      staleThresholdSeconds: staleSeconds,
      defaultSchoolId: schoolId,
      firebaseApiKey: apiKey,
      firebaseAppId: appId,
      firebaseMessagingSenderId: senderId,
      firebaseProjectId: projectId,
    );
  }
}
