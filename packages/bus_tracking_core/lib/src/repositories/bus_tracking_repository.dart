import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../demo/nagpur_demo_route.dart';
import '../models/bus.dart';
import '../models/child_student.dart';
import '../models/driver_profile.dart';
import '../models/live_location.dart';
import '../models/parent_profile.dart';
import '../models/route_point.dart';
import '../models/trip_status.dart';
import 'firestore_paths.dart';

class UnauthorizedBusAccessException implements Exception {
  UnauthorizedBusAccessException(this.message);
  final String message;

  @override
  String toString() => 'UnauthorizedBusAccessException: $message';
}

class ParentBusAssignment {
  const ParentBusAssignment({required this.child, required this.bus});

  final ChildStudent child;
  final Bus bus;
}

abstract class BusTrackingRepository {
  Future<DriverProfile?> getDriverProfile({
    required String schoolId,
    required String driverId,
  });

  Future<Bus?> getAssignedBusForDriver({
    required String schoolId,
    required String driverId,
  });

  Future<void> upsertLiveLocation({
    required String schoolId,
    required LiveLocation location,
    bool useServerTimestamp = true,
  });

  Future<ParentProfile?> getParentProfile({
    required String schoolId,
    required String parentId,
  });

  Future<List<ParentBusAssignment>> getAuthorizedBusAssignmentsForParent({
    required String schoolId,
    required String parentId,
  });

  Stream<LiveLocation?> watchLiveLocation({
    required String schoolId,
    required String busId,
  });

  Stream<List<RoutePoint>> watchRouteHistory({
    required String schoolId,
    required String busId,
  });

  Future<LiveLocation?> getLiveLocation({
    required String schoolId,
    required String busId,
  });
}

class FirestoreBusTrackingRepository implements BusTrackingRepository {
  FirestoreBusTrackingRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<DriverProfile?> getDriverProfile({
    required String schoolId,
    required String driverId,
  }) async {
    final snap = await _firestore
        .doc(FirestorePaths.driver(schoolId, driverId))
        .get();
    if (!snap.exists || snap.data() == null) return null;
    return DriverProfile.fromMap(snap.id, snap.data()!);
  }

  @override
  Future<Bus?> getAssignedBusForDriver({
    required String schoolId,
    required String driverId,
  }) async {
    final driver = await getDriverProfile(
      schoolId: schoolId,
      driverId: driverId,
    );
    if (driver == null || driver.assignedBusId.isEmpty) return null;

    final busSnap = await _firestore
        .doc(FirestorePaths.bus(schoolId, driver.assignedBusId))
        .get();
    if (!busSnap.exists || busSnap.data() == null) return null;

    final bus = Bus.fromMap(busSnap.id, busSnap.data()!);
    if (bus.driverId != driverId || bus.schoolId != schoolId) {
      throw UnauthorizedBusAccessException(
        'Driver $driverId is not authorized for bus ${bus.busNumber}.',
      );
    }
    return bus;
  }

  /// Overwrites the single live location document for [location.busId].
  /// Never creates historical coordinate documents.
  @override
  Future<void> upsertLiveLocation({
    required String schoolId,
    required LiveLocation location,
    bool useServerTimestamp = true,
  }) async {
    final busSnap = await _firestore
        .doc(FirestorePaths.bus(schoolId, location.busId))
        .get();
    if (!busSnap.exists || busSnap.data() == null) {
      throw UnauthorizedBusAccessException(
        'Bus ${location.busId} does not exist in school $schoolId.',
      );
    }
    final bus = Bus.fromMap(busSnap.id, busSnap.data()!);
    if (bus.driverId != location.driverId || bus.schoolId != schoolId) {
      throw UnauthorizedBusAccessException(
        'Driver ${location.driverId} cannot update unauthorized bus ${location.busId}.',
      );
    }

    final liveLocationRef = _firestore.doc(
      FirestorePaths.liveLocation(schoolId, location.busId),
    );
    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(liveLocationRef);
      final existingPoints = _routePointsFromMap(existing.data());
      final routePoints = _pruneRouteHistory([
        ...existingPoints,
        RoutePoint.fromLiveLocation(location),
      ], location.updatedAt);

      transaction.set(liveLocationRef, {
        ...location.toFirestoreMap(useServerTimestamp: useServerTimestamp),
        'routePoints': routePoints
            .map((point) => point.toFirestoreMap())
            .toList(growable: false),
      }, SetOptions(merge: true));
    });
  }

  @override
  Future<ParentProfile?> getParentProfile({
    required String schoolId,
    required String parentId,
  }) async {
    final snap = await _firestore
        .doc(FirestorePaths.parent(schoolId, parentId))
        .get();
    if (!snap.exists || snap.data() == null) return null;
    return ParentProfile.fromMap(snap.id, snap.data()!);
  }

  @override
  Future<List<ParentBusAssignment>> getAuthorizedBusAssignmentsForParent({
    required String schoolId,
    required String parentId,
  }) async {
    final childrenQuery = await _firestore
        .collection(FirestorePaths.childrenCollection(schoolId))
        .where('parentId', isEqualTo: parentId)
        .where('schoolId', isEqualTo: schoolId)
        .get();

    final assignments = <ParentBusAssignment>[];
    for (final childDoc in childrenQuery.docs) {
      final child = ChildStudent.fromMap(childDoc.id, childDoc.data());
      if (child.schoolId != schoolId || child.busId.isEmpty) continue;

      final busSnap = await _firestore
          .doc(FirestorePaths.bus(schoolId, child.busId))
          .get();
      if (!busSnap.exists || busSnap.data() == null) continue;

      final bus = Bus.fromMap(busSnap.id, busSnap.data()!);
      if (bus.schoolId != schoolId) continue;

      assignments.add(ParentBusAssignment(child: child, bus: bus));
    }
    return assignments;
  }

  @override
  Stream<LiveLocation?> watchLiveLocation({
    required String schoolId,
    required String busId,
  }) {
    return _firestore
        .doc(FirestorePaths.liveLocation(schoolId, busId))
        .snapshots()
        .map((snap) {
          if (!snap.exists || snap.data() == null) return null;
          return LiveLocation.fromMap(snap.id, snap.data()!);
        });
  }

  @override
  Stream<List<RoutePoint>> watchRouteHistory({
    required String schoolId,
    required String busId,
  }) {
    return _firestore
        .doc(FirestorePaths.liveLocation(schoolId, busId))
        .snapshots()
        .map((snap) => _routePointsFromMap(snap.data()));
  }

  @override
  Future<LiveLocation?> getLiveLocation({
    required String schoolId,
    required String busId,
  }) async {
    final snap = await _firestore
        .doc(FirestorePaths.liveLocation(schoolId, busId))
        .get();
    if (!snap.exists || snap.data() == null) return null;
    return LiveLocation.fromMap(snap.id, snap.data()!);
  }
}

/// In-memory demo repository with simulated Nagpur GPS route for testing
/// without a physical GPS device or live Firebase project.
class DemoBusTrackingRepository implements BusTrackingRepository {
  DemoBusTrackingRepository({
    this.schoolId = 'montfort_nagpur',
    this.autoSimulateRoute = true,
    this.simulationInterval = const Duration(seconds: 3),
  }) {
    final first = NagpurDemoRoute.waypoints.first;
    _liveLocations[demoBusId] = LiveLocation(
      busId: demoBusId,
      latitude: first.latitude,
      longitude: first.longitude,
      speed: first.speedKmh,
      heading: first.heading,
      updatedAt: DateTime.now(),
      tripStatus: TripStatus.active,
      driverId: demoDriverId,
    );
    _routeHistory = [RoutePoint.fromLiveLocation(_liveLocations[demoBusId]!)];
  }

  static const String demoSchoolId = 'montfort_nagpur';
  static const String demoBusId = 'bus_04';
  static const String demoDriverId = 'driver_rajesh';
  static const String demoParentId = 'parent_ananya';

  final String schoolId;
  final bool autoSimulateRoute;
  final Duration simulationInterval;

  final Map<String, LiveLocation> _liveLocations = {};
  final StreamController<LiveLocation?> _controller =
      StreamController<LiveLocation?>.broadcast();
  final StreamController<List<RoutePoint>> _historyController =
      StreamController<List<RoutePoint>>.broadcast();
  Timer? _simTimer;
  int _waypointIndex = 0;
  List<RoutePoint> _routeHistory = [];

  DriverProfile get _demoDriver => DriverProfile(
    id: demoDriverId,
    name: 'Rajesh Deshmukh',
    email: 'driver@montfortnagpur.edu.in',
    schoolId: schoolId,
    assignedBusId: demoBusId,
    phone: '+91 98230 11223',
  );

  Bus get _demoBus => Bus(
    id: demoBusId,
    busNumber: 'MH-31-CB-0404 (Bus 04)',
    driverId: demoDriverId,
    isActive: true,
    schoolId: schoolId,
    routeName: 'Civil Lines - Dharampeth - Montfort School',
  );

  ParentProfile get _demoParent => ParentProfile(
    id: demoParentId,
    name: 'Priya Sharma',
    email: 'parent@montfortnagpur.edu.in',
    schoolId: schoolId,
    childrenIds: const ['child_aarav'],
    phone: '+91 98231 44556',
  );

  ChildStudent get _demoChild => ChildStudent(
    id: 'child_aarav',
    name: 'Aarav Sharma',
    grade: 'Class 5 - Section B',
    parentId: demoParentId,
    schoolId: schoolId,
    busId: demoBusId,
  );

  void startRouteSimulation() {
    _simTimer?.cancel();
    _simTimer = Timer.periodic(simulationInterval, (_) {
      final current = _liveLocations[demoBusId];
      if (current != null && current.tripStatus != TripStatus.active) {
        return;
      }
      _waypointIndex = (_waypointIndex + 1) % NagpurDemoRoute.waypoints.length;
      final wp = NagpurDemoRoute.waypoints[_waypointIndex];
      final next = LiveLocation(
        busId: demoBusId,
        latitude: wp.latitude,
        longitude: wp.longitude,
        speed: wp.speedKmh,
        heading: wp.heading,
        updatedAt: DateTime.now(),
        tripStatus: TripStatus.active,
        driverId: demoDriverId,
      );
      _liveLocations[demoBusId] = next;
      _appendRoutePoint(RoutePoint.fromLiveLocation(next));
      if (!_controller.isClosed) {
        _controller.add(next);
      }
    });
  }

  void stopRouteSimulation() {
    _simTimer?.cancel();
    _simTimer = null;
  }

  void dispose() {
    stopRouteSimulation();
    _controller.close();
    _historyController.close();
  }

  @override
  Future<DriverProfile?> getDriverProfile({
    required String schoolId,
    required String driverId,
  }) async {
    if (schoolId != this.schoolId) return null;
    return _demoDriver;
  }

  @override
  Future<Bus?> getAssignedBusForDriver({
    required String schoolId,
    required String driverId,
  }) async {
    if (schoolId != this.schoolId) return null;
    if (driverId != demoDriverId && driverId.isNotEmpty) {
      throw UnauthorizedBusAccessException(
        'Driver $driverId is not assigned to any bus at Montfort School Nagpur.',
      );
    }
    return _demoBus;
  }

  @override
  Future<void> upsertLiveLocation({
    required String schoolId,
    required LiveLocation location,
    bool useServerTimestamp = true,
  }) async {
    if (schoolId != this.schoolId ||
        location.busId != demoBusId ||
        location.driverId != demoDriverId) {
      throw UnauthorizedBusAccessException(
        'Unauthorized bus location update for ${location.busId}.',
      );
    }
    _liveLocations[location.busId] = location;
    _appendRoutePoint(RoutePoint.fromLiveLocation(location));
    if (!_controller.isClosed) {
      _controller.add(location);
    }
  }

  @override
  Future<ParentProfile?> getParentProfile({
    required String schoolId,
    required String parentId,
  }) async {
    if (schoolId != this.schoolId) return null;
    return _demoParent;
  }

  @override
  Future<List<ParentBusAssignment>> getAuthorizedBusAssignmentsForParent({
    required String schoolId,
    required String parentId,
  }) async {
    if (schoolId != this.schoolId) return const [];
    return [ParentBusAssignment(child: _demoChild, bus: _demoBus)];
  }

  @override
  Stream<LiveLocation?> watchLiveLocation({
    required String schoolId,
    required String busId,
  }) {
    if (autoSimulateRoute && _simTimer == null) {
      startRouteSimulation();
    }
    return Stream<LiveLocation?>.multi((multi) {
      multi.add(_liveLocations[busId]);
      final sub = _controller.stream.listen((loc) {
        if (loc == null || loc.busId == busId) {
          multi.add(loc);
        }
      });
      multi.onCancel = sub.cancel;
    });
  }

  @override
  Stream<List<RoutePoint>> watchRouteHistory({
    required String schoolId,
    required String busId,
  }) {
    return Stream<List<RoutePoint>>.multi((multi) {
      multi.add(List<RoutePoint>.unmodifiable(_routeHistory));
      final sub = _historyController.stream.listen(multi.add);
      multi.onCancel = sub.cancel;
    });
  }

  @override
  Future<LiveLocation?> getLiveLocation({
    required String schoolId,
    required String busId,
  }) async {
    return _liveLocations[busId];
  }

  void _appendRoutePoint(RoutePoint point) {
    _routeHistory = _pruneRouteHistory([
      ..._routeHistory,
      point,
    ], point.updatedAt);
    if (!_historyController.isClosed) {
      _historyController.add(List<RoutePoint>.unmodifiable(_routeHistory));
    }
  }
}

List<RoutePoint> _routePointsFromMap(Map<String, dynamic>? data) {
  final rawPoints = data?['routePoints'];
  if (rawPoints is! List) return const [];
  return [
    for (final rawPoint in rawPoints)
      if (rawPoint is Map)
        RoutePoint.fromMap(Map<String, dynamic>.from(rawPoint)),
  ];
}

List<RoutePoint> _pruneRouteHistory(
  List<RoutePoint> points,
  DateTime currentTime,
) {
  final cutoff = currentTime.subtract(const Duration(hours: 1));
  return [
    for (final point in points)
      if (!point.updatedAt.isBefore(cutoff)) point,
  ];
}
