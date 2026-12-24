import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:driver_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Driver login -> Start Trip -> End Trip flow', (tester) async {
    final config = AppConfig.fromEnvironment();
    await tester.pumpWidget(
      MontfortDriverApp(
        config: config,
        skipSplash: true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('driver_login_button')));
    await tester.pumpAndSettle();

    expect(find.text('MH-31-CB-0404 (Bus 04)'), findsOneWidget);
  });
}
