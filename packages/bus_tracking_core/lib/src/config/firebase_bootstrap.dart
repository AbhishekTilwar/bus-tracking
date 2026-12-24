import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'app_config.dart';

class FirebaseBootstrap {
  static bool _initialized = false;

  static Future<bool> initialize(AppConfig config) async {
    if (_initialized) return true;
    if (config.demoMode && !config.useFirebaseEmulator) {
      return false;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: config.firebaseOptions);
      }

      if (config.useFirebaseEmulator) {
        await FirebaseAuth.instance.useAuthEmulator(
          config.emulatorHost,
          config.authEmulatorPort,
        );
        FirebaseFirestore.instance.useFirestoreEmulator(
          config.emulatorHost,
          config.firestoreEmulatorPort,
        );
      }

      _initialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }
}
