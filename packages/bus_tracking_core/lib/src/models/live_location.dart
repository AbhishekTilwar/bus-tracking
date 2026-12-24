import 'package:cloud_firestore/cloud_firestore.dart';

import 'trip_status.dart';

class LiveLocation {
  const LiveLocation({
    required this.busId,
    required this.latitude,
    required this.longitude,
    required this.speed,
    required this.heading,
    required this.updatedAt,
    required this.tripStatus,
    required this.driverId,
  });

  final String busId;
  final double latitude;
  final double longitude;
  final double speed;
  final double heading;
  final DateTime updatedAt;
  final TripStatus tripStatus;
  final String driverId;

  bool isStale({
    DateTime? now,
    Duration threshold = const Duration(minutes: 3),
  }) {
    final current = now ?? DateTime.now();
    return current.difference(updatedAt) > threshold;
  }

  bool get isTripActive => tripStatus == TripStatus.active;

  factory LiveLocation.fromMap(String busId, Map<String, dynamic> map) {
    final rawUpdatedAt = map['updatedAt'];
    DateTime parsedTime;
    if (rawUpdatedAt is Timestamp) {
      parsedTime = rawUpdatedAt.toDate();
    } else if (rawUpdatedAt is DateTime) {
      parsedTime = rawUpdatedAt;
    } else if (rawUpdatedAt is String) {
      parsedTime =
          DateTime.tryParse(rawUpdatedAt) ??
          DateTime.fromMillisecondsSinceEpoch(0);
    } else if (rawUpdatedAt is int) {
      parsedTime = DateTime.fromMillisecondsSinceEpoch(rawUpdatedAt);
    } else {
      parsedTime = DateTime.now();
    }

    return LiveLocation(
      busId: busId,
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      speed: (map['speed'] as num?)?.toDouble() ?? 0.0,
      heading: (map['heading'] as num?)?.toDouble() ?? 0.0,
      updatedAt: parsedTime,
      tripStatus: TripStatus.fromString(map['tripStatus'] as String?),
      driverId: (map['driverId'] as String?) ?? '',
    );
  }

  /// Writes to Firestore using server timestamp when [useServerTimestamp] is true.
  Map<String, dynamic> toFirestoreMap({bool useServerTimestamp = true}) => {
    'latitude': latitude,
    'longitude': longitude,
    'speed': speed,
    'heading': heading,
    'updatedAt': useServerTimestamp
        ? FieldValue.serverTimestamp()
        : Timestamp.fromDate(updatedAt),
    'tripStatus': tripStatus.value,
    'driverId': driverId,
  };

  Map<String, dynamic> toJsonMap() => {
    'busId': busId,
    'latitude': latitude,
    'longitude': longitude,
    'speed': speed,
    'heading': heading,
    'updatedAt': updatedAt.toIso8601String(),
    'tripStatus': tripStatus.value,
    'driverId': driverId,
  };
}
