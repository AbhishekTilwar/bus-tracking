import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../demo/nagpur_demo_route.dart';
import '../theme/montfort_theme.dart';
import 'montfort_basemap_layer.dart';

/// NomadMingle WelcomeBackdrop-style living city map for login screens:
/// - Real Nagpur street basemap drifting imperceptibly under a subtle zoom
/// - Soft warm/sky washes so the logo and sign-in card pop cleanly
/// - Animated dotted bus route with pulsing Montfort School & live bus pins
class MontfortMapLoginBackdrop extends StatefulWidget {
  const MontfortMapLoginBackdrop({super.key});

  @override
  State<MontfortMapLoginBackdrop> createState() =>
      _MontfortMapLoginBackdropState();
}

class _MontfortMapLoginBackdropState extends State<MontfortMapLoginBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _ambient.value = 0.25;
    } else {
      _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xFFF6F1E7)),
            ClipRect(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _ambient,
                  builder: (_, child) {
                    final a = _ambient.value * math.pi * 2;
                    return Transform.translate(
                      offset: Offset(math.sin(a) * 16, math.cos(a * 0.8) * 10),
                      child: Transform.scale(scale: 1.16, child: child),
                    );
                  },
                  child: const FlutterMap(
                    options: MapOptions(
                      initialCenter: LatLng(
                        NagpurDemoRoute.schoolLat + 0.012,
                        NagpurDemoRoute.schoolLng + 0.015,
                      ),
                      initialZoom: 13.6,
                      interactionOptions: InteractionOptions(
                        flags: InteractiveFlag.none,
                      ),
                    ),
                    children: [
                      Opacity(opacity: 0.92, child: MontfortBasemapLayer()),
                    ],
                  ),
                ),
              ),
            ),
            // Soft NomadMingle-style washes fading into the login form
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.35, 0.72, 1.0],
                  colors: [
                    const Color(0xFFF6F1E7).withValues(alpha: 0.38),
                    const Color(0xFFF4F8FF).withValues(alpha: 0.58),
                    const Color(0xFFF4F8FF).withValues(alpha: 0.88),
                    const Color(0xFFF4F8FF).withValues(alpha: 0.96),
                  ],
                ),
              ),
            ),
            // Animated dotted bus route + pulsing pins overlay
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: _ambient,
                builder: (_, _) => CustomPaint(
                  painter: _RouteMotionOverlayPainter(_ambient.value),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteMotionOverlayPainter extends CustomPainter {
  _RouteMotionOverlayPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final p1 = Offset(size.width * 0.14, size.height * 0.17);
    final p2 = Offset(size.width * 0.50, size.height * 0.11);
    final p3 = Offset(size.width * 0.86, size.height * 0.19);

    final routePath = Path()
      ..moveTo(p1.dx, p1.dy)
      ..quadraticBezierTo(size.width * 0.32, size.height * 0.08, p2.dx, p2.dy)
      ..quadraticBezierTo(size.width * 0.68, size.height * 0.14, p3.dx, p3.dy);

    final dashPaint = Paint()
      ..color = MontfortColors.royalBlue.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    for (final metric in routePath.computeMetrics()) {
      const dash = 7.0;
      const gap = 7.0;
      double dist = 0;
      while (dist < metric.length) {
        final end = math.min(dist + dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, end), dashPaint);
        dist += dash + gap;
      }

      // Moving traveller / bus dot along the dotted route
      final pos = metric.getTangentForOffset(metric.length * t)?.position;
      if (pos != null) {
        canvas.drawCircle(
          pos,
          10,
          Paint()..color = MontfortColors.royalBlue.withValues(alpha: 0.18),
        );
        canvas.drawCircle(pos, 5.5, Paint()..color = MontfortColors.royalBlue);
        canvas.drawCircle(pos, 2.2, Paint()..color = Colors.white);
      }
    }

    // Pulsing stop pins
    final pulse = (math.sin(t * math.pi * 4) + 1) / 2;
    for (final pt in [p1, p2, p3]) {
      canvas.drawCircle(
        pt,
        8 + pulse * 8,
        Paint()
          ..color = MontfortColors.skyBlue.withValues(
            alpha: 0.28 * (1 - pulse),
          ),
      );
      canvas.drawCircle(pt, 6, Paint()..color = Colors.white);
      canvas.drawCircle(pt, 4, Paint()..color = MontfortColors.royalBlue);
    }
  }

  @override
  bool shouldRepaint(covariant _RouteMotionOverlayPainter oldDelegate) =>
      oldDelegate.t != t;
}
