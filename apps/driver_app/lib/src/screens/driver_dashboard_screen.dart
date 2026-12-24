import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../controllers/driver_trip_controller.dart';
import '../services/foreground_location_service.dart';

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({
    super.key,
    required this.controller,
    required this.isDemoMode,
    required this.onSignOut,
  });

  final DriverTripController controller;
  final bool isDemoMode;
  final VoidCallback onSignOut;

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onUpdate);
    widget.controller.initialize();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onUpdate);
    super.dispose();
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;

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
                    'Montfort Driver',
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
              child: StatusBadge(label: 'DEMO GPS', tone: StatusTone.info),
            ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: widget.onSignOut,
          ),
        ],
      ),
      body: c.isLoading
          ? const Center(child: CircularProgressIndicator())
          : c.assignedBus == null
          ? AppStateCard(
              icon: Icons.gpp_bad_outlined,
              iconColor: MontfortColors.dangerRed,
              title: 'No Authorized Bus Assigned',
              message:
                  c.errorMessage ??
                  'Your driver account is not linked to an active bus.',
              actionLabel: 'Retry',
              onAction: c.initialize,
            )
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MotionEntrance(child: _buildBusHeaderCard(c)),
                    const SizedBox(height: 16),
                    MotionEntrance(
                      delay: const Duration(milliseconds: 90),
                      child: _buildTelemetryGrid(c),
                    ),
                    if (c.errorMessage != null) ...[
                      const SizedBox(height: 16),
                      _buildBanner(
                        icon: Icons.warning_amber_rounded,
                        color: MontfortColors.dangerRed,
                        text: c.errorMessage!,
                      ),
                    ],
                    if (!c.isOnline || c.hasPendingOfflineUpdate) ...[
                      const SizedBox(height: 16),
                      _buildBanner(
                        icon: Icons.cloud_off_rounded,
                        color: MontfortColors.warningAmber,
                        text: !c.isOnline
                            ? 'No internet connection. Latest GPS coordinate is saved locally and will sync automatically.'
                            : 'Syncing latest pending GPS coordinate...',
                      ),
                    ],
                    const SizedBox(height: 24),
                    MotionEntrance(
                      delay: const Duration(milliseconds: 160),
                      child: _buildActionButtons(c),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildBusHeaderCard(DriverTripController c) {
    final isLive = c.isLiveReporting;
    final statusTone = isLive
        ? StatusTone.success
        : c.tripStatus == TripStatus.active
        ? StatusTone.warning
        : StatusTone.neutral;
    final statusLabel = isLive
        ? 'LIVE TRACKING'
        : c.tripStatus == TripStatus.active
        ? 'TRACKING PAUSED'
        : c.tripStatus.label.toUpperCase();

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.directions_bus_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ASSIGNED BUS',
                      style: TextStyle(
                        color: MontfortColors.skyBlue,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      c.assignedBus!.busNumber,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Driver',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  Text(
                    c.driver?.name ?? 'Assigned Driver',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: StatusBadge(
                  label: statusLabel,
                  tone: statusTone,
                  pulse: isLive,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTelemetryGrid(DriverTripController c) {
    final gpsOk = c.gpsState == GpsPermissionState.granted;
    final lastUpdatedText = c.lastLocationUpdate == null
        ? 'No updates yet'
        : DateFormat('hh:mm:ss a').format(c.lastLocationUpdate!);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            _StatusRow(
              icon: Icons.gps_fixed_rounded,
              label: 'GPS Status',
              badge: StatusBadge(
                label: gpsOk ? 'GPS Ready' : 'GPS Disabled',
                tone: gpsOk ? StatusTone.success : StatusTone.danger,
              ),
            ),
            const Divider(height: 24),
            _StatusRow(
              icon: Icons.wifi_rounded,
              label: 'Internet Connectivity',
              badge: StatusBadge(
                label: c.isOnline ? 'Online' : 'Offline',
                tone: c.isOnline ? StatusTone.success : StatusTone.danger,
              ),
            ),
            const Divider(height: 24),
            _StatusRow(
              icon: Icons.schedule_rounded,
              label: 'Last Location Update',
              trailingText: lastUpdatedText,
            ),
            if (c.lastLocation != null) ...[
              const Divider(height: 24),
              _StatusRow(
                icon: Icons.my_location_rounded,
                label: 'Coordinates',
                trailingText:
                    '${c.lastLocation!.latitude.toStringAsFixed(4)}, ${c.lastLocation!.longitude.toStringAsFixed(4)}',
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBanner({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(DriverTripController c) {
    final isActive = c.tripStatus == TripStatus.active;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 68,
          child: ElevatedButton.icon(
            key: const Key('start_trip_button'),
            onPressed: isActive || c.isBusy ? null : c.startTrip,
            style: ElevatedButton.styleFrom(
              backgroundColor: MontfortColors.successGreen,
              disabledBackgroundColor: MontfortColors.successGreen.withValues(
                alpha: 0.35,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            icon: const Icon(Icons.play_arrow_rounded, size: 30),
            label: const Text(
              'START TRIP',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 68,
          child: ElevatedButton.icon(
            key: const Key('end_trip_button'),
            onPressed: !isActive || c.isBusy ? null : c.endTrip,
            style: ElevatedButton.styleFrom(
              backgroundColor: MontfortColors.dangerRed,
              disabledBackgroundColor: MontfortColors.dangerRed.withValues(
                alpha: 0.3,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            icon: const Icon(Icons.stop_rounded, size: 30),
            label: const Text(
              'END TRIP',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.icon,
    required this.label,
    this.badge,
    this.trailingText,
  });

  final IconData icon;
  final String label;
  final Widget? badge;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 22, color: MontfortColors.royalBlue),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: MontfortColors.textPrimary,
            ),
          ),
        ),
        ?badge,
        if (trailingText != null)
          Text(
            trailingText!,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: MontfortColors.textSecondary,
            ),
          ),
      ],
    );
  }
}
