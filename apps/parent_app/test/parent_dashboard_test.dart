import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parent_app/src/screens/parent_home_screen.dart';

void main() {
  testWidgets(
    'Parent home dashboard displays child, assigned bus, and status',
    (tester) async {
      final repo = DemoBusTrackingRepository(autoSimulateRoute: false);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: MontfortTheme.light(),
            home: ParentHomeScreen(
              repository: repo,
              schoolId: DemoBusTrackingRepository.demoSchoolId,
              parentId: DemoBusTrackingRepository.demoParentId,
              staleThreshold: const Duration(minutes: 3),
              isDemoMode: true,
              onSignOut: () {},
              enableConnectivityListener: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Priya Sharma'), findsOneWidget);
      expect(find.text('Aarav Sharma'), findsOneWidget);
      expect(find.text('MH-31-CB-0404 (Bus 04)'), findsOneWidget);
      expect(find.text('Live on Route'), findsOneWidget);
      expect(find.byKey(const Key('track_bus_button')), findsOneWidget);

      repo.dispose();
    },
  );

  testWidgets('Parent home dashboard flags stale bus location', (tester) async {
    final repo = DemoBusTrackingRepository(autoSimulateRoute: false);
    await repo.upsertLiveLocation(
      schoolId: DemoBusTrackingRepository.demoSchoolId,
      location: LiveLocation(
        busId: DemoBusTrackingRepository.demoBusId,
        latitude: 21.1165,
        longitude: 79.0480,
        speed: 0,
        heading: 0,
        updatedAt: DateTime.now().subtract(const Duration(minutes: 10)),
        tripStatus: TripStatus.active,
        driverId: DemoBusTrackingRepository.demoDriverId,
      ),
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          theme: MontfortTheme.light(),
          home: ParentHomeScreen(
            repository: repo,
            schoolId: DemoBusTrackingRepository.demoSchoolId,
            parentId: DemoBusTrackingRepository.demoParentId,
            staleThreshold: const Duration(minutes: 3),
            isDemoMode: true,
            onSignOut: () {},
            enableConnectivityListener: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Location Stale'), findsOneWidget);

    repo.dispose();
  });
}
