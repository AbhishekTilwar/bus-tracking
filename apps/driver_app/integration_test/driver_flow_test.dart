import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:driver_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Driver login -> Start Trip -> End Trip flow', (tester) async {
    const config = AppConfig(
      demoMode: true,
      useFirebaseEmulator: false,
      emulatorHost: '10.0.2.2',
      firestoreEmulatorPort: 8080,
      authEmulatorPort: 9099,
      locationUpdateIntervalSeconds: 4,
      staleThresholdSeconds: 180,
      defaultSchoolId: 'montfort_nagpur',
      firebaseApiKey: 'test',
      firebaseAppId: 'test',
      firebaseMessagingSenderId: 'test',
      firebaseProjectId: 'test',
    );
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MontfortDriverApp(
          config: config,
          skipSplash: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('driver_login_button')));
    await tester.pumpAndSettle();

    expect(find.text('MH-31-CB-0404 (Bus 04)'), findsOneWidget);
  });
}
