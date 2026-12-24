import 'dart:async';

import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

class BusTrackingScreen extends StatefulWidget {
  const BusTrackingScreen({
    super.key,
    required this.assignment,
    required this.repository,
    required this.schoolId,
    required this.staleThreshold,
  });

  final ParentBusAssignment assignment;
  final BusTrackingRepository repository;
  final String schoolId;
  final Duration staleThreshold;

  @override
  State<BusTrackingScreen> createState() => _BusTrackingScreenState();
}

class _BusTrackingScreenState extends State<BusTrackingScreen>
    with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();
  late final AnimationController _markerAnim;

  StreamSubscription<LiveLocation?>? _sub;
  StreamSubscription<List<RoutePoint>>? _historySub;
  LiveLocation? _latestLocation;
  List<RoutePoint> _routeHistory = const [];
  LatLng _fromPos = const LatLng(
    NagpurDemoRoute.schoolLat,
    NagpurDemoRoute.schoolLng,
  );
  LatLng _toPos = const LatLng(
    NagpurDemoRoute.schoolLat,
    NagpurDemoRoute.schoolLng,
  );
  LatLng _displayPos = const LatLng(
    NagpurDemoRoute.schoolLat,
    NagpurDemoRoute.schoolLng,
  );
  bool _hasReceivedData = false;
  String? _streamError;

  @override
  void initState() {
    super.initState();
    _markerAnim =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 900),
        )..addListener(() {
          final t = Curves.easeInOut.transform(_markerAnim.value);
          setState(() {
            _displayPos = LatLng(
              _fromPos.latitude + (_toPos.latitude - _fromPos.latitude) * t,
              _fromPos.longitude + (_toPos.longitude - _fromPos.longitude) * t,
            );
          });
        });

    _sub = widget.repository
        .watchLiveLocation(
          schoolId: widget.schoolId,
          busId: widget.assignment.bus.id,
        )
        .listen(
          (loc) {
            if (!mounted) return;
            setState(() {
              _hasReceivedData = true;
              _streamError = null;
              _latestLocation = loc;
            });

            if (loc != null) {
              final next = LatLng(loc.latitude, loc.longitude);
              _fromPos = _displayPos;
              _toPos = next;
              _markerAnim
                ..reset()
                ..forward();
              try {
                _mapController.move(next, _mapController.camera.zoom);
              } catch (_) {}
            }
          },
          onError: (Object err) {
            if (!mounted) return;
            setState(() {
              _hasReceivedData = true;
              _streamError = 'Unable to connect to live bus feed: $err';
            });
          },
        );

    _historySub = widget.repository
        .watchRouteHistory(
          schoolId: widget.schoolId,
          busId: widget.assignment.bus.id,
        )
        .listen(
          (history) {
            if (!mounted) return;
            setState(() => _routeHistory = history);
          },
          onError: (Object err) {
            if (!mounted) return;
            setState(() {
              _streamError = 'Unable to load bus route history: $err';
            });
          },
        );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _historySub?.cancel();
    _markerAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = _latestLocation;
    final isStale =
        loc != null && loc.isStale(threshold: widget.staleThreshold);
    final isOffline = loc == null || !loc.isTripActive;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.assignment.bus.busNumber,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              'Tracking ${widget.assignment.child.name}\'s Bus',
              style: const TextStyle(
                fontSize: 12,
                color: MontfortColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: StatusBadge(
              label: isOffline
                  ? 'Offline'
                  : isStale
                  ? 'Stale GPS'
                  : 'GPS Live',
              tone: isOffline
                  ? StatusTone.danger
                  : isStale
                  ? StatusTone.warning
                  : StatusTone.success,
              pulse: !isOffline && !isStale,
            ),
          ),
        ],
      ),
      body: !_hasReceivedData
          ? const Center(child: CircularProgressIndicator())
          : _streamError != null
          ? AppStateCard(
              icon: Icons.cloud_off_rounded,
              iconColor: MontfortColors.dangerRed,
              title: 'Connection Error',
              message: _streamError!,
            )
          : Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _displayPos,
                    initialZoom: 14.5,
                  ),
                  children: [
                    const MontfortBasemapLayer(
                      userAgentPackageName: 'com.montfortnagpur.parent_app',
                    ),
                    if (_routeHistory.length > 1)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: _routeHistory
                                .map(
                                  (point) =>
                                      LatLng(point.latitude, point.longitude),
                                )
                                .toList(growable: false),
                            color: MontfortColors.royalBlue.withValues(
                              alpha: 0.75,
                            ),
                            strokeWidth: 5,
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        const Marker(
                          point: LatLng(
                            NagpurDemoRoute.schoolLat,
                            NagpurDemoRoute.schoolLng,
                          ),
                          width: 44,
                          height: 44,
                          child: _SchoolMarker(),
                        ),
                        if (loc != null)
                          Marker(
                            point: _displayPos,
                            width: 72,
                            height: 72,
                            child: _BusMarker(
                              busNumber: widget.assignment.bus.busNumber,
                              isLive: !isOffline && !isStale,
                            ),
                          ),
                      ],
                    ),
                    ExpandableAttributionLayer(
                      alignment: Alignment.bottomRight,
                      expandedBuilder: (_) =>
                          const Text('© OpenFreeMap © OpenStreetMap'),
                    ),
                  ],
                ),
                if (isStale || isOffline)
                  Positioned(
                    top: 14,
                    left: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isOffline
                            ? MontfortColors.dangerRed
                            : MontfortColors.warningAmber,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isOffline
                                ? Icons.directions_bus_outlined
                                : Icons.warning_amber_rounded,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              isOffline
                                  ? 'Bus is currently offline or the trip has not started.'
                                  : 'Location updates have paused. Showing last known position.',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 20,
                  child: MotionEntrance(
                    offsetY: 28,
                    child: Card(
                      elevation: 6,
                      shadowColor: MontfortColors.deepRoyal.withValues(
                        alpha: 0.14,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.directions_bus_rounded,
                                  color: MontfortColors.royalBlue,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    widget.assignment.bus.busNumber,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                if (loc != null)
                                  Text(
                                    '${loc.speed.toStringAsFixed(0)} km/h',
                                    style: const TextStyle(
                                      color: MontfortColors.royalBlue,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    loc == null
                                        ? 'No GPS signal yet'
                                        : 'Updated: ${DateFormat('hh:mm:ss a').format(loc.updatedAt)}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium,
                                  ),
                                ),
                                if (_routeHistory.length > 1)
                                  TextButton.icon(
                                    key: const Key('fit_route_button'),
                                    onPressed: () {
                                      final pts = _routeHistory
                                          .map(
                                            (p) =>
                                                LatLng(p.latitude, p.longitude),
                                          )
                                          .toList(growable: false);
                                      try {
                                        _mapController.fitCamera(
                                          CameraFit.coordinates(
                                            coordinates: pts,
                                            padding: const EdgeInsets.fromLTRB(
                                              48,
                                              80,
                                              48,
                                              170,
                                            ),
                                          ),
                                        );
                                      } catch (_) {}
                                    },
                                    icon: const Icon(
                                      Icons.route_rounded,
                                      size: 16,
                                    ),
                                    label: Text('1h (${_routeHistory.length})'),
                                  ),
                                TextButton.icon(
                                  onPressed: () {
                                    _mapController.move(_displayPos, 15.0);
                                  },
                                  icon: const Icon(
                                    Icons.my_location_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Center'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _BusMarker extends StatelessWidget {
  const _BusMarker({required this.busNumber, required this.isLive});

  final String busNumber;
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: isLive ? MontfortColors.royalBlue : MontfortColors.textSecondary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color:
                (isLive
                        ? MontfortColors.royalBlue
                        : MontfortColors.textSecondary)
                    .withValues(alpha: 0.4),
            blurRadius: 12,
          ),
        ],
      ),
      child: const Icon(
        Icons.directions_bus_rounded,
        color: Colors.white,
        size: 26,
      ),
    );

    return AnimatedPulseBeacon(
      color: MontfortColors.skyBlue,
      size: 72,
      active: isLive,
      child: badge,
    );
  }
}

class _SchoolMarker extends StatelessWidget {
  const _SchoolMarker();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: MontfortColors.goldAccent,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
      ),
      child: const Icon(Icons.school_rounded, color: Colors.white, size: 22),
    );
  }
}
