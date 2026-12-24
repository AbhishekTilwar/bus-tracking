import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:driver_app/src/controllers/driver_trip_controller.dart';
import 'package:driver_app/src/screens/driver_dashboard_screen.dart';
import 'package:driver_app/src/services/foreground_location_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'Driver dashboard shows assigned bus and handles Start/End Trip',
    (tester) async {
      final repo = DemoBusTrackingRepository(autoSimulateRoute: false);
      final controller = DriverTripController(
        repository: repo,
        locationProvider: SimulatedLocationProvider(),
        offlineQueue: OfflineLocationQueue(),
        schoolId: DemoBusTrackingRepository.demoSchoolId,
        driverId: DemoBusTrackingRepository.demoDriverId,
        updateInterval: const Duration(seconds: 60),
        enableConnectivityListener: false,
      );

      // Ensure initial trip status is idle so Start Trip is enabled.
      await repo.upsertLiveLocation(
        schoolId: DemoBusTrackingRepository.demoSchoolId,
        location: LiveLocation(
          busId: DemoBusTrackingRepository.demoBusId,
          latitude: 21.1165,
          longitude: 79.0480,
          speed: 0,
          heading: 0,
          updatedAt: DateTime.now(),
          tripStatus: TripStatus.idle,
          driverId: DemoBusTrackingRepository.demoDriverId,
        ),
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: MontfortTheme.light(),
            home: DriverDashboardScreen(
              controller: controller,
              isDemoMode: true,
              onSignOut: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MH-31-CB-0404 (Bus 04)'), findsOneWidget);
      expect(find.text('Rajesh Deshmukh'), findsOneWidget);
      expect(find.byKey(const Key('start_trip_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('start_trip_button')));
      await tester.pumpAndSettle();

      expect(controller.tripStatus, TripStatus.active);
      expect(find.text('LIVE TRACKING'), findsOneWidget);

      await tester.tap(find.byKey(const Key('end_trip_button')));
      await tester.pumpAndSettle();

      expect(controller.tripStatus, TripStatus.ended);

      controller.dispose();
      repo.dispose();
    },
  );

  testWidgets(
    'Driver dashboard does not claim live when GPS permission denied',
    (tester) async {
      final repo = DemoBusTrackingRepository(autoSimulateRoute: false);
      await repo.upsertLiveLocation(
        schoolId: DemoBusTrackingRepository.demoSchoolId,
        location: LiveLocation(
          busId: DemoBusTrackingRepository.demoBusId,
          latitude: 21.1165,
          longitude: 79.0480,
          speed: 0,
          heading: 0,
          updatedAt: DateTime.now(),
          tripStatus: TripStatus.idle,
          driverId: DemoBusTrackingRepository.demoDriverId,
        ),
      );

      final controller = DriverTripController(
        repository: repo,
        locationProvider: SimulatedLocationProvider(
          simulatedPermission: GpsPermissionState.denied,
        ),
        offlineQueue: OfflineLocationQueue(),
        schoolId: DemoBusTrackingRepository.demoSchoolId,
        driverId: DemoBusTrackingRepository.demoDriverId,
        updateInterval: const Duration(seconds: 60),
        enableConnectivityListener: false,
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: MontfortTheme.light(),
            home: DriverDashboardScreen(
              controller: controller,
              isDemoMode: true,
              onSignOut: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('start_trip_button')));
      await tester.pumpAndSettle();

      expect(controller.isLiveReporting, isFalse);
      expect(find.text('GPS Disabled'), findsOneWidget);

      controller.dispose();
      repo.dispose();
    },
  );
}
