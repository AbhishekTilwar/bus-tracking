import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:geolocator/geolocator.dart';

enum GpsPermissionState { granted, denied, deniedForever, serviceDisabled }

class GpsSample {
  const GpsSample({
    required this.latitude,
    required this.longitude,
    required this.speed,
    required this.heading,
  });

  final double latitude;
  final double longitude;
  final double speed;
  final double heading;
}

abstract class LocationProvider {
  Future<GpsPermissionState> ensurePermissions();
  Future<GpsSample> getCurrentSample();
  Future<void> startForegroundService({required String busNumber});
  Future<void> stopForegroundService();
}

@pragma('vm:entry-point')
void startDriverForegroundCallback() {
  FlutterForegroundTask.setTaskHandler(_DriverLocationTaskHandler());
}

class _DriverLocationTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {
    FlutterForegroundTask.sendDataToMain({'tick': timestamp.toIso8601String()});
  }

  @override
  Future<void> onDestroy(DateTime timestamp) async {}
}

class DeviceLocationProvider implements LocationProvider {
  bool _initialized = false;

  void _initForegroundTask() {
    if (_initialized) return;
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'montfort_bus_tracking_channel',
        channelName: 'School Bus Tracking',
        channelDescription:
            'Keeps GPS tracking active for Montfort School Nagpur buses.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(60000),
        autoRunOnBoot: false,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
    _initialized = true;
  }

  @override
  Future<GpsPermissionState> ensurePermissions() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return GpsPermissionState.serviceDisabled;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      return GpsPermissionState.denied;
    }
    if (permission == LocationPermission.deniedForever) {
      return GpsPermissionState.deniedForever;
    }
    return GpsPermissionState.granted;
  }

  @override
  Future<GpsSample> getCurrentSample() async {
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return GpsSample(
      latitude: pos.latitude,
      longitude: pos.longitude,
      speed: (pos.speed * 3.6).clamp(0, 120),
      heading: pos.heading.isNaN ? 0 : pos.heading,
    );
  }

  @override
  Future<void> startForegroundService({required String busNumber}) async {
    _initForegroundTask();
    final running = await FlutterForegroundTask.isRunningService;
    if (running) return;
    await FlutterForegroundTask.startService(
      serviceId: 404,
      notificationTitle: 'School Bus Tracking Active',
      notificationText: 'Montfort School Nagpur • $busNumber live GPS active',
      callback: startDriverForegroundCallback,
    );
  }

  @override
  Future<void> stopForegroundService() async {
    if (!_initialized) return;
    final running = await FlutterForegroundTask.isRunningService;
    if (running) {
      await FlutterForegroundTask.stopService();
    }
  }
}

/// Simulated GPS provider for demo mode and emulator testing without a physical GPS.
class SimulatedLocationProvider implements LocationProvider {
  SimulatedLocationProvider({
    this.simulatedPermission = GpsPermissionState.granted,
  });

  final GpsPermissionState simulatedPermission;
  int _index = 0;

  @override
  Future<GpsPermissionState> ensurePermissions() async => simulatedPermission;

  @override
  Future<GpsSample> getCurrentSample() async {
    final wp = _waypoints[_index % _waypoints.length];
    _index++;
    return wp;
  }

  @override
  Future<void> startForegroundService({required String busNumber}) async {}

  @override
  Future<void> stopForegroundService() async {}

  static const List<GpsSample> _waypoints = [
    GpsSample(latitude: 21.1165, longitude: 79.0480, speed: 18, heading: 35),
    GpsSample(latitude: 21.1210, longitude: 79.0525, speed: 26, heading: 42),
    GpsSample(latitude: 21.1268, longitude: 79.0588, speed: 30, heading: 50),
    GpsSample(latitude: 21.1325, longitude: 79.0642, speed: 28, heading: 45),
    GpsSample(latitude: 21.1384, longitude: 79.0705, speed: 24, heading: 48),
    GpsSample(latitude: 21.1432, longitude: 79.0768, speed: 22, heading: 60),
    GpsSample(latitude: 21.1465, longitude: 79.0835, speed: 25, heading: 75),
    GpsSample(latitude: 21.1458, longitude: 79.0882, speed: 20, heading: 120),
    GpsSample(latitude: 21.1390, longitude: 79.0810, speed: 29, heading: 215),
    GpsSample(latitude: 21.1310, longitude: 79.0720, speed: 32, heading: 225),
    GpsSample(latitude: 21.1235, longitude: 79.0610, speed: 27, heading: 230),
    GpsSample(latitude: 21.1190, longitude: 79.0530, speed: 19, heading: 240),
  ];
}
