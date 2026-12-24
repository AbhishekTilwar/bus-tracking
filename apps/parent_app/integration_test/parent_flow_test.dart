import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:parent_app/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Parent login -> Home -> Track Bus Live flow', (tester) async {
    final config = AppConfig.fromEnvironment();
    await tester.pumpWidget(
      MontfortParentApp(
        config: config,
        skipSplash: true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('parent_login_button')));
    await tester.pumpAndSettle();

    expect(find.text('Aarav Sharma'), findsOneWidget);
    await tester.tap(find.byKey(const Key('track_bus_button')));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Tracking Aarav Sharma\'s Bus'), findsOneWidget);
  });
}
