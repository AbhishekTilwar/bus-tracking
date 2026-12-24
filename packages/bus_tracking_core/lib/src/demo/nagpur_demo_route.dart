class RouteWaypoint {
  const RouteWaypoint({
    required this.latitude,
    required this.longitude,
    required this.heading,
    required this.speedKmh,
    required this.landmark,
  });

  final double latitude;
  final double longitude;
  final double heading;
  final double speedKmh;
  final String landmark;
}

/// Simulated school bus route around Montfort School Nagpur (Hingna / Civil Lines / Sitabuldi).
class NagpurDemoRoute {
  static const double schoolLat = 21.1165;
  static const double schoolLng = 79.0480;

  static const List<RouteWaypoint> waypoints = [
    RouteWaypoint(
      latitude: 21.1165,
      longitude: 79.0480,
      heading: 35,
      speedKmh: 18,
      landmark: 'Montfort School Nagpur Gate',
    ),
    RouteWaypoint(
      latitude: 21.1210,
      longitude: 79.0525,
      heading: 42,
      speedKmh: 26,
      landmark: 'Subhash Nagar Metro',
    ),
    RouteWaypoint(
      latitude: 21.1268,
      longitude: 79.0588,
      heading: 50,
      speedKmh: 30,
      landmark: 'Ambazari Lake Road',
    ),
    RouteWaypoint(
      latitude: 21.1325,
      longitude: 79.0642,
      heading: 45,
      speedKmh: 28,
      landmark: 'Shankar Nagar Square',
    ),
    RouteWaypoint(
      latitude: 21.1384,
      longitude: 79.0705,
      heading: 48,
      speedKmh: 24,
      landmark: 'Dharampeth Main Road',
    ),
    RouteWaypoint(
      latitude: 21.1432,
      longitude: 79.0768,
      heading: 60,
      speedKmh: 22,
      landmark: 'Law College Square',
    ),
    RouteWaypoint(
      latitude: 21.1465,
      longitude: 79.0835,
      heading: 75,
      speedKmh: 25,
      landmark: 'Civil Lines',
    ),
    RouteWaypoint(
      latitude: 21.1458,
      longitude: 79.0882,
      heading: 120,
      speedKmh: 20,
      landmark: 'Zero Mile / Sitabuldi',
    ),
    RouteWaypoint(
      latitude: 21.1390,
      longitude: 79.0810,
      heading: 215,
      speedKmh: 29,
      landmark: 'Ramdaspeth',
    ),
    RouteWaypoint(
      latitude: 21.1310,
      longitude: 79.0720,
      heading: 225,
      speedKmh: 32,
      landmark: 'Bajaj Nagar',
    ),
    RouteWaypoint(
      latitude: 21.1235,
      longitude: 79.0610,
      heading: 230,
      speedKmh: 27,
      landmark: 'IT Park Road',
    ),
    RouteWaypoint(
      latitude: 21.1190,
      longitude: 79.0530,
      heading: 240,
      speedKmh: 19,
      landmark: 'Approaching Montfort School',
    ),
  ];
}
