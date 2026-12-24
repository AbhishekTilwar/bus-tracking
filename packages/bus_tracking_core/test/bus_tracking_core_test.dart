import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Models', () {
    test('LiveLocation detects staleness accurately', () {
      final now = DateTime(2026, 12, 24, 8, 30);
      final fresh = LiveLocation(
        busId: 'bus_04',
        latitude: 21.1165,
        longitude: 79.0480,
        speed: 25,
        heading: 45,
        updatedAt: now.subtract(const Duration(seconds: 40)),
        tripStatus: TripStatus.active,
        driverId: 'driver_1',
      );
      final stale = LiveLocation(
        busId: 'bus_04',
        latitude: 21.1165,
        longitude: 79.0480,
        speed: 0,
        heading: 45,
        updatedAt: now.subtract(const Duration(minutes: 5)),
        tripStatus: TripStatus.active,
        driverId: 'driver_1',
      );

      expect(fresh.isStale(now: now), isFalse);
      expect(stale.isStale(now: now), isTrue);
    });

    test('Bus serializes and deserializes cleanly', () {
      const bus = Bus(
        id: 'bus_04',
        busNumber: 'MH-31-CB-0404',
        driverId: 'driver_1',
        isActive: true,
        schoolId: 'montfort_nagpur',
      );
      final restored = Bus.fromMap('bus_04', bus.toMap());
      expect(restored.busNumber, 'MH-31-CB-0404');
      expect(restored.driverId, 'driver_1');
      expect(restored.schoolId, 'montfort_nagpur');
      expect(restored.isActive, isTrue);
    });
  });

  group('FirestoreBusTrackingRepository', () {
    late FakeFirebaseFirestore firestore;
    late FirestoreBusTrackingRepository repo;
    const schoolId = 'montfort_nagpur';

    setUp(() async {
      firestore = FakeFirebaseFirestore();
      repo = FirestoreBusTrackingRepository(firestore);

      await firestore.doc(FirestorePaths.driver(schoolId, 'driver_1')).set({
        'name': 'Rajesh Deshmukh',
        'email': 'driver@montfortnagpur.edu.in',
        'schoolId': schoolId,
        'assignedBusId': 'bus_04',
      });
      await firestore.doc(FirestorePaths.bus(schoolId, 'bus_04')).set({
        'busNumber': 'MH-31-CB-0404',
        'driverId': 'driver_1',
        'isActive': true,
        'schoolId': schoolId,
      });
      await firestore.doc(FirestorePaths.bus(schoolId, 'bus_09')).set({
        'busNumber': 'MH-31-CB-0909',
        'driverId': 'driver_2',
        'isActive': true,
        'schoolId': schoolId,
      });
      await firestore.doc(FirestorePaths.parent(schoolId, 'parent_1')).set({
        'name': 'Priya Sharma',
        'email': 'parent@montfortnagpur.edu.in',
        'schoolId': schoolId,
        'childrenIds': ['child_1'],
      });
      await firestore.doc(FirestorePaths.child(schoolId, 'child_1')).set({
        'name': 'Aarav Sharma',
        'grade': 'Class 5B',
        'parentId': 'parent_1',
        'schoolId': schoolId,
        'busId': 'bus_04',
      });
    });

    test(
      'overwrites live location and stores a rolling one-hour route',
      () async {
        await repo.upsertLiveLocation(
          schoolId: schoolId,
          useServerTimestamp: false,
          location: LiveLocation(
            busId: 'bus_04',
            latitude: 21.1165,
            longitude: 79.0480,
            speed: 20,
            heading: 30,
            updatedAt: DateTime(2026, 12, 24, 8, 0),
            tripStatus: TripStatus.active,
            driverId: 'driver_1',
          ),
        );

        await repo.upsertLiveLocation(
          schoolId: schoolId,
          useServerTimestamp: false,
          location: LiveLocation(
            busId: 'bus_04',
            latitude: 21.1325,
            longitude: 79.0642,
            speed: 28,
            heading: 45,
            updatedAt: DateTime(2026, 12, 24, 8, 1),
            tripStatus: TripStatus.active,
            driverId: 'driver_1',
          ),
        );

        final collectionSnap = await firestore
            .collection(FirestorePaths.liveLocationsCollection(schoolId))
            .get();

        expect(collectionSnap.docs.length, 1);
        expect(collectionSnap.docs.first.id, 'bus_04');
        expect(collectionSnap.docs.first.data()['latitude'], 21.1325);
        expect(collectionSnap.docs.first.data()['longitude'], 79.0642);
        final routePoints =
            collectionSnap.docs.first.data()['routePoints'] as List;
        expect(routePoints, hasLength(2));
        expect(routePoints.last['latitude'], 21.1325);
        expect(routePoints.last['longitude'], 79.0642);
      },
    );

    test('prunes route points older than one hour', () async {
      final baseTime = DateTime(2026, 12, 24, 8, 0);
      await repo.upsertLiveLocation(
        schoolId: schoolId,
        useServerTimestamp: false,
        location: LiveLocation(
          busId: 'bus_04',
          latitude: 21.1165,
          longitude: 79.0480,
          speed: 20,
          heading: 30,
          updatedAt: baseTime,
          tripStatus: TripStatus.active,
          driverId: 'driver_1',
        ),
      );
      await repo.upsertLiveLocation(
        schoolId: schoolId,
        useServerTimestamp: false,
        location: LiveLocation(
          busId: 'bus_04',
          latitude: 21.1325,
          longitude: 79.0642,
          speed: 28,
          heading: 45,
          updatedAt: baseTime.add(const Duration(hours: 1)),
          tripStatus: TripStatus.active,
          driverId: 'driver_1',
        ),
      );

      final snap = await firestore
          .doc(FirestorePaths.liveLocation(schoolId, 'bus_04'))
          .get();
      final routePoints = snap.data()!['routePoints'] as List;
      expect(routePoints, hasLength(2));

      await repo.upsertLiveLocation(
        schoolId: schoolId,
        useServerTimestamp: false,
        location: LiveLocation(
          busId: 'bus_04',
          latitude: 21.1400,
          longitude: 79.0700,
          speed: 30,
          heading: 50,
          updatedAt: baseTime.add(const Duration(hours: 1, minutes: 1)),
          tripStatus: TripStatus.active,
          driverId: 'driver_1',
        ),
      );

      final prunedSnap = await firestore
          .doc(FirestorePaths.liveLocation(schoolId, 'bus_04'))
          .get();
      final prunedPoints = prunedSnap.data()!['routePoints'] as List;
      expect(prunedPoints, hasLength(2));
      expect(prunedPoints.first['latitude'], 21.1325);
      expect(prunedPoints.last['latitude'], 21.1400);
    });

    test(
      'rejects unauthorized driver attempting to update another bus',
      () async {
        expect(
          () => repo.upsertLiveLocation(
            schoolId: schoolId,
            useServerTimestamp: false,
            location: LiveLocation(
              busId: 'bus_09',
              latitude: 21.12,
              longitude: 79.05,
              speed: 15,
              heading: 10,
              updatedAt: DateTime.now(),
              tripStatus: TripStatus.active,
              driverId: 'driver_1',
            ),
          ),
          throwsA(isA<UnauthorizedBusAccessException>()),
        );
      },
    );

    test('parent fetches only authorized child bus assignments', () async {
      final assignments = await repo.getAuthorizedBusAssignmentsForParent(
        schoolId: schoolId,
        parentId: 'parent_1',
      );
      expect(assignments.length, 1);
      expect(assignments.first.child.name, 'Aarav Sharma');
      expect(assignments.first.bus.id, 'bus_04');
    });
  });
}
