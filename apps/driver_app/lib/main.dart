import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'src/controllers/driver_trip_controller.dart';
import 'src/screens/driver_dashboard_screen.dart';
import 'src/screens/driver_login_screen.dart';
import 'src/services/foreground_location_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  await FirebaseBootstrap.initialize(config);
  runApp(MontfortDriverApp(config: config));
}

class MontfortDriverApp extends StatefulWidget {
  const MontfortDriverApp({
    super.key,
    required this.config,
    this.repositoryOverride,
    this.locationProviderOverride,
    this.skipSplash = false,
  });

  final AppConfig config;
  final BusTrackingRepository? repositoryOverride;
  final LocationProvider? locationProviderOverride;
  final bool skipSplash;

  @override
  State<MontfortDriverApp> createState() => _MontfortDriverAppState();
}

class _MontfortDriverAppState extends State<MontfortDriverApp> {
  late bool _showSplash;
  String? _authenticatedDriverId;
  DriverTripController? _controller;
  late final BusTrackingRepository _repository;

  @override
  void initState() {
    super.initState();
    _showSplash = !widget.skipSplash;
    _repository =
        widget.repositoryOverride ??
        (widget.config.demoMode && !widget.config.useFirebaseEmulator
            ? DemoBusTrackingRepository(
                schoolId: widget.config.defaultSchoolId,
                autoSimulateRoute: false,
              )
            : FirestoreBusTrackingRepository(FirebaseFirestore.instance));
  }

  @override
  void dispose() {
    _controller?.dispose();
    final repo = _repository;
    if (repo is DemoBusTrackingRepository) {
      repo.dispose();
    }
    super.dispose();
  }

  void _onAuthenticated(String driverId) {
    _controller?.dispose();
    final provider =
        widget.locationProviderOverride ??
        (widget.config.demoMode
            ? SimulatedLocationProvider()
            : DeviceLocationProvider());

    _controller = DriverTripController(
      repository: _repository,
      locationProvider: provider,
      offlineQueue: OfflineLocationQueue(),
      schoolId: widget.config.defaultSchoolId,
      driverId: driverId,
      updateInterval: widget.config.locationUpdateInterval,
    );
    setState(() => _authenticatedDriverId = driverId);
  }

  Future<void> _onSignOut() async {
    _controller?.dispose();
    _controller = null;
    if (!widget.config.demoMode || widget.config.useFirebaseEmulator) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
    }
    setState(() => _authenticatedDriverId = null);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Montfort School Nagpur - Driver',
      debugShowCheckedModeBanner: false,
      theme: MontfortTheme.light(),
      home: _showSplash
          ? MontfortSplashScreen(
              appRoleTitle: 'Driver Companion',
              onFinished: () => setState(() => _showSplash = false),
            )
          : _authenticatedDriverId == null
          ? DriverLoginScreen(
              config: widget.config,
              onAuthenticated: _onAuthenticated,
            )
          : DriverDashboardScreen(
              controller: _controller!,
              isDemoMode: widget.config.demoMode,
              onSignOut: _onSignOut,
            ),
    );
  }
}
