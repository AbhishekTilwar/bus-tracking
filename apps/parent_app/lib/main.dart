import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:driver_app/driver_app.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'src/screens/parent_home_screen.dart';
import 'src/screens/unified_login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  await FirebaseBootstrap.initialize(config);
  runApp(MontfortUnifiedApp(config: config));
}

class MontfortUnifiedApp extends StatefulWidget {
  const MontfortUnifiedApp({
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
  State<MontfortUnifiedApp> createState() => _MontfortUnifiedAppState();
}

typedef MontfortParentApp = MontfortUnifiedApp;

class _MontfortUnifiedAppState extends State<MontfortUnifiedApp> {
  late bool _showSplash;
  AppRole? _authenticatedRole;
  String? _authenticatedId;
  DriverTripController? _driverController;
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
    _driverController?.dispose();
    final repo = _repository;
    if (repo is DemoBusTrackingRepository) {
      repo.dispose();
    }
    super.dispose();
  }

  void _onAuthenticated(AppRole role, String id) {
    _driverController?.dispose();
    _driverController = null;

    if (role == AppRole.driver) {
      final provider =
          widget.locationProviderOverride ??
          (widget.config.demoMode
              ? SimulatedLocationProvider()
              : DeviceLocationProvider());
      _driverController = DriverTripController(
        repository: _repository,
        locationProvider: provider,
        offlineQueue: OfflineLocationQueue(),
        schoolId: widget.config.defaultSchoolId,
        driverId: id,
        updateInterval: widget.config.locationUpdateInterval,
      );
    }

    setState(() {
      _authenticatedRole = role;
      _authenticatedId = id;
    });
  }

  Future<void> _onSignOut() async {
    if (!widget.config.demoMode || widget.config.useFirebaseEmulator) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
    }
    _driverController?.dispose();
    _driverController = null;
    setState(() {
      _authenticatedRole = null;
      _authenticatedId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Montfort School Nagpur - Bus Tracking',
      debugShowCheckedModeBanner: false,
      theme: MontfortTheme.light(),
      home: _showSplash
          ? MontfortSplashScreen(
              appRoleTitle: 'Bus Tracking',
              onFinished: () => setState(() => _showSplash = false),
            )
          : _authenticatedRole == null
          ? UnifiedLoginScreen(
              config: widget.config,
              onAuthenticated: _onAuthenticated,
            )
          : _authenticatedRole == AppRole.parent
          ? ParentHomeScreen(
              repository: _repository,
              schoolId: widget.config.defaultSchoolId,
              parentId: _authenticatedId!,
              staleThreshold: widget.config.staleThreshold,
              isDemoMode: widget.config.demoMode,
              onSignOut: _onSignOut,
            )
          : DriverDashboardScreen(
              controller: _driverController!,
              isDemoMode: widget.config.demoMode,
              onSignOut: _onSignOut,
            ),
    );
  }
}
