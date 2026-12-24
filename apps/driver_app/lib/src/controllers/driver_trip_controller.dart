import 'dart:async';

import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../services/foreground_location_service.dart';

class DriverTripController extends ChangeNotifier {
  DriverTripController({
    required this.repository,
    required this.locationProvider,
    required this.offlineQueue,
    required this.schoolId,
    required this.driverId,
    required this.updateInterval,
    this.enableConnectivityListener = true,
  });

  final BusTrackingRepository repository;
  final LocationProvider locationProvider;
  final OfflineLocationQueue offlineQueue;
  final String schoolId;
  final String driverId;
  final Duration updateInterval;
  final bool enableConnectivityListener;

  DriverProfile? driver;
  Bus? assignedBus;
  TripStatus tripStatus = TripStatus.idle;
  GpsPermissionState gpsState = GpsPermissionState.granted;
  bool isOnline = true;
  bool isLoading = true;
  bool isBusy = false;
  bool hasPendingOfflineUpdate = false;
  DateTime? lastLocationUpdate;
  LiveLocation? lastLocation;
  String? errorMessage;

  Timer? _trackingTimer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  bool get isLiveReporting =>
      tripStatus == TripStatus.active &&
      gpsState == GpsPermissionState.granted &&
      isOnline &&
      !hasPendingOfflineUpdate;

  Future<void> initialize() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    if (enableConnectivityListener) {
      try {
        final results = await Connectivity().checkConnectivity();
        isOnline = !results.contains(ConnectivityResult.none);
        _connectivitySub = Connectivity().onConnectivityChanged.listen((res) {
          final nowOnline = !res.contains(ConnectivityResult.none);
          if (nowOnline != isOnline) {
            isOnline = nowOnline;
            notifyListeners();
            if (isOnline) {
              flushPendingOfflineLocation();
            }
          }
        });
      } catch (_) {
        isOnline = true;
      }
    }

    try {
      driver = await repository.getDriverProfile(
        schoolId: schoolId,
        driverId: driverId,
      );
      assignedBus = await repository.getAssignedBusForDriver(
        schoolId: schoolId,
        driverId: driverId,
      );
      if (assignedBus == null) {
        errorMessage =
            'No authorized bus is assigned to your account. Please contact Montfort School Transport Office.';
      } else {
        final existing = await repository.getLiveLocation(
          schoolId: schoolId,
          busId: assignedBus!.id,
        );
        if (existing != null) {
          lastLocation = existing;
          lastLocationUpdate = existing.updatedAt;
          tripStatus = existing.tripStatus;
        }
      }
    } on UnauthorizedBusAccessException catch (e) {
      errorMessage = e.message;
    } catch (e) {
      errorMessage = 'Failed to load driver assignment: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> startTrip() async {
    if (assignedBus == null || isBusy) return;
    isBusy = true;
    errorMessage = null;
    notifyListeners();

    try {
      gpsState = await locationProvider.ensurePermissions();
      if (gpsState != GpsPermissionState.granted) {
        errorMessage = gpsState == GpsPermissionState.serviceDisabled
            ? 'GPS is turned off. Please enable Location Services to start the trip.'
            : 'Location permission is required to track the school bus.';
        return;
      }

      await locationProvider.startForegroundService(
        busNumber: assignedBus!.busNumber,
      );

      tripStatus = TripStatus.active;
      notifyListeners();

      await collectAndPublishLocation();

      _trackingTimer?.cancel();
      _trackingTimer = Timer.periodic(updateInterval, (_) {
        collectAndPublishLocation();
      });
    } catch (e) {
      errorMessage = 'Unable to start trip: $e';
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> endTrip() async {
    if (assignedBus == null || isBusy) return;
    isBusy = true;
    errorMessage = null;
    notifyListeners();

    try {
      _trackingTimer?.cancel();
      _trackingTimer = null;
      await locationProvider.stopForegroundService();

      tripStatus = TripStatus.ended;

      final finalLoc = LiveLocation(
        busId: assignedBus!.id,
        latitude: lastLocation?.latitude ?? NagpurDemoRoute.schoolLat,
        longitude: lastLocation?.longitude ?? NagpurDemoRoute.schoolLng,
        speed: 0,
        heading: lastLocation?.heading ?? 0,
        updatedAt: DateTime.now(),
        tripStatus: TripStatus.ended,
        driverId: driverId,
      );

      await _writeOrQueue(finalLoc);
    } catch (e) {
      errorMessage = 'Unable to end trip cleanly: $e';
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> collectAndPublishLocation() async {
    if (assignedBus == null || tripStatus != TripStatus.active) return;

    try {
      final sample = await locationProvider.getCurrentSample();
      final loc = LiveLocation(
        busId: assignedBus!.id,
        latitude: sample.latitude,
        longitude: sample.longitude,
        speed: sample.speed,
        heading: sample.heading,
        updatedAt: DateTime.now(),
        tripStatus: TripStatus.active,
        driverId: driverId,
      );
      await _writeOrQueue(loc);
    } catch (e) {
      errorMessage = 'GPS update failed: $e';
      notifyListeners();
    }
  }

  Future<void> _writeOrQueue(LiveLocation loc) async {
    lastLocation = loc;
    if (!isOnline) {
      await offlineQueue.saveLatestPending(loc);
      hasPendingOfflineUpdate = true;
      notifyListeners();
      return;
    }

    try {
      await repository.upsertLiveLocation(schoolId: schoolId, location: loc);
      await offlineQueue.clear();
      hasPendingOfflineUpdate = false;
      lastLocationUpdate = loc.updatedAt;
      errorMessage = null;
    } on UnauthorizedBusAccessException catch (e) {
      errorMessage = e.message;
      _trackingTimer?.cancel();
      tripStatus = TripStatus.idle;
    } catch (_) {
      // Network interruption: store only latest pending coordinate locally.
      await offlineQueue.saveLatestPending(loc);
      hasPendingOfflineUpdate = true;
    }
    notifyListeners();
  }

  Future<void> flushPendingOfflineLocation() async {
    final pending = await offlineQueue.getLatestPending();
    if (pending == null || !isOnline) return;
    try {
      await repository.upsertLiveLocation(
        schoolId: schoolId,
        location: pending,
      );
      await offlineQueue.clear();
      hasPendingOfflineUpdate = false;
      lastLocationUpdate = pending.updatedAt;
      notifyListeners();
    } catch (_) {
      hasPendingOfflineUpdate = true;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _trackingTimer?.cancel();
    _connectivitySub?.cancel();
    super.dispose();
  }
}
