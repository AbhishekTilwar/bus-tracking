import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parent_app/src/screens/unified_login_screen.dart';

void main() {
  testWidgets('Unified login provides parent and driver access', (
    tester,
  ) async {
    AppRole? selectedRole;
    String? selectedId;

    await tester.pumpWidget(
      MaterialApp(
        theme: MontfortTheme.light(),
        home: UnifiedLoginScreen(
          config: AppConfig.fromEnvironment(),
          onAuthenticated: (role, id) {
            selectedRole = role;
            selectedId = id;
          },
        ),
      ),
    );

    expect(find.byKey(const Key('parent_login_button')), findsOneWidget);

    await tester.tap(find.text('Driver'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('driver_login_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('driver_login_button')));
    await tester.pumpAndSettle();

    expect(selectedRole, AppRole.driver);
    expect(selectedId, DemoBusTrackingRepository.demoDriverId);
  });
}
