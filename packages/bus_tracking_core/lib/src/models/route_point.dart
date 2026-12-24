import 'package:cloud_firestore/cloud_firestore.dart';

import 'live_location.dart';

class RoutePoint {
  const RoutePoint({
    required this.latitude,
    required this.longitude,
    required this.updatedAt,
  });

  final double latitude;
  final double longitude;
  final DateTime updatedAt;

  factory RoutePoint.fromMap(Map<String, dynamic> map) {
    final rawUpdatedAt = map['updatedAt'];
    final updatedAt = rawUpdatedAt is Timestamp
        ? rawUpdatedAt.toDate()
        : rawUpdatedAt is DateTime
        ? rawUpdatedAt
        : rawUpdatedAt is String
        ? DateTime.tryParse(rawUpdatedAt)
        : rawUpdatedAt is int
        ? DateTime.fromMillisecondsSinceEpoch(rawUpdatedAt)
        : null;

    return RoutePoint(
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0,
      updatedAt: updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  factory RoutePoint.fromLiveLocation(LiveLocation location) => RoutePoint(
    latitude: location.latitude,
    longitude: location.longitude,
    updatedAt: location.updatedAt,
  );

  Map<String, dynamic> toFirestoreMap() => {
    'latitude': latitude,
    'longitude': longitude,
    'updatedAt': Timestamp.fromDate(updatedAt),
  };
}
