import 'dart:async';

import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'bus_tracking_screen.dart';

class ParentHomeScreen extends StatefulWidget {
  const ParentHomeScreen({
    super.key,
    required this.repository,
    required this.schoolId,
    required this.parentId,
    required this.staleThreshold,
    required this.isDemoMode,
    required this.onSignOut,
    this.enableConnectivityListener = true,
  });

  final BusTrackingRepository repository;
  final String schoolId;
  final String parentId;
  final Duration staleThreshold;
  final bool isDemoMode;
  final VoidCallback onSignOut;
  final bool enableConnectivityListener;

  @override
  State<ParentHomeScreen> createState() => _ParentHomeScreenState();
}

class _ParentHomeScreenState extends State<ParentHomeScreen> {
  ParentProfile? _parent;
  List<ParentBusAssignment> _assignments = const [];
  bool _loading = true;
  bool _isOnline = true;
  String? _error;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  @override
  void initState() {
    super.initState();
    _initConnectivity();
    _loadData();
  }

  void _initConnectivity() {
    if (!widget.enableConnectivityListener) return;
    try {
      Connectivity().checkConnectivity().then((res) {
        if (mounted) {
          setState(() => _isOnline = !res.contains(ConnectivityResult.none));
        }
      });
      _connSub = Connectivity().onConnectivityChanged.listen((res) {
        if (mounted) {
          setState(() => _isOnline = !res.contains(ConnectivityResult.none));
        }
      });
    } catch (_) {
      _isOnline = true;
    }
  }

  @override
  void dispose() {
    _connSub?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final parent = await widget.repository.getParentProfile(
        schoolId: widget.schoolId,
        parentId: widget.parentId,
      );
      final assignments = await widget.repository
          .getAuthorizedBusAssignmentsForParent(
            schoolId: widget.schoolId,
            parentId: widget.parentId,
          );
      if (!mounted) return;
      setState(() {
        _parent = parent;
        _assignments = assignments;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load bus assignment: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            MontfortLogo(size: 34),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Montfort Parent',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Montfort School Nagpur',
                    style: TextStyle(
                      fontSize: 11,
                      color: MontfortColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (widget.isDemoMode)
            const Padding(
              padding: EdgeInsets.only(right: 6),
              child: StatusBadge(label: 'DEMO', tone: StatusTone.info),
            ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: widget.onSignOut,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? AppStateCard(
              icon: Icons.error_outline_rounded,
              iconColor: MontfortColors.dangerRed,
              title: 'Could Not Load Dashboard',
              message: _error!,
              actionLabel: 'Try Again',
              onAction: _loadData,
            )
          : _assignments.isEmpty
          ? AppStateCard(
              icon: Icons.directions_bus_outlined,
              title: 'No Bus Assigned Yet',
              message:
                  'No school bus is currently linked to your child\'s profile at Montfort School Nagpur.',
              actionLabel: 'Refresh',
              onAction: _loadData,
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (!_isOnline)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: MontfortColors.warningAmber.withValues(
                            alpha: 0.12,
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.wifi_off_rounded,
                              color: MontfortColors.warningAmber,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'You are offline. Live bus updates will resume when connected.',
                                style: TextStyle(
                                  color: MontfortColors.warningAmber,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  MotionEntrance(child: _buildWelcomeHeader()),
                  const SizedBox(height: 18),
                  for (var i = 0; i < _assignments.length; i++) ...[
                    MotionEntrance(
                      delay: Duration(milliseconds: 90 * (i + 1)),
                      child: _ChildBusCard(
                        assignment: _assignments[i],
                        repository: widget.repository,
                        schoolId: widget.schoolId,
                        staleThreshold: widget.staleThreshold,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildWelcomeHeader() {
    final parentName = _parent?.name ?? 'Parent';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [MontfortColors.royalBlue, MontfortColors.deepRoyal],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome back,',
                  style: TextStyle(color: MontfortColors.skyBlue, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  parentName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Montfort School Nagpur Transport',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChildBusCard extends StatelessWidget {
  const _ChildBusCard({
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
  Widget build(BuildContext context) {
    return StreamBuilder<LiveLocation?>(
      stream: repository.watchLiveLocation(
        schoolId: schoolId,
        busId: assignment.bus.id,
      ),
      builder: (context, snapshot) {
        final loc = snapshot.data;
        final isStale = loc == null
            ? true
            : loc.isStale(threshold: staleThreshold);
        final isLive = loc != null && loc.isTripActive && !isStale;

        final statusLabel = loc == null
            ? 'Bus Offline'
            : !loc.isTripActive
            ? 'Trip Not Active'
            : isStale
            ? 'Location Stale'
            : 'Live on Route';

        final statusTone = isLive
            ? StatusTone.success
            : loc != null && loc.isTripActive
            ? StatusTone.warning
            : StatusTone.neutral;

        final updatedText = loc == null
            ? 'Waiting for driver update'
            : 'Updated ${DateFormat('hh:mm:ss a').format(loc.updatedAt)}';

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: MontfortColors.royalBlue.withValues(
                        alpha: 0.12,
                      ),
                      child: const Icon(
                        Icons.face_rounded,
                        color: MontfortColors.royalBlue,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            assignment.child.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (assignment.child.grade.isNotEmpty)
                            Text(
                              assignment.child.grade,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                        ],
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      child: StatusBadge(
                        key: ValueKey('$statusLabel-$statusTone'),
                        label: statusLabel,
                        tone: statusTone,
                        pulse: isLive,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: MontfortColors.softBlueBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.directions_bus_rounded,
                            color: MontfortColors.royalBlue,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              assignment.bus.busNumber,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: MontfortColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            color: MontfortColors.textSecondary,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            updatedText,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  key: const Key('track_bus_button'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => BusTrackingScreen(
                          assignment: assignment,
                          repository: repository,
                          schoolId: schoolId,
                          staleThreshold: staleThreshold,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.map_rounded),
                  label: const Text('Track Bus Live'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
