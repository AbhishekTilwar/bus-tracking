import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../demo/nagpur_demo_route.dart';
import '../theme/montfort_theme.dart';
import 'montfort_basemap_layer.dart';

/// NomadMingle WelcomeBackdrop-style living city map for login screens:
/// - Warm sand/mint ground with organic breathing topographic contours fallback
/// - Real Nagpur street basemap drifting subtly under a gentle zoom
/// - Soft radial clearing around the logo and vertical washes for the card
/// - Map-anchored teardrop stop pins with ripples and gentle bobbing
/// - Curved dashed route that draws itself with a moving bus marker along it
class MontfortMapLoginBackdrop extends StatefulWidget {
  const MontfortMapLoginBackdrop({super.key});

  @override
  State<MontfortMapLoginBackdrop> createState() =>
      _MontfortMapLoginBackdropState();
}

class _MontfortMapLoginBackdropState extends State<MontfortMapLoginBackdrop>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );
  bool _started = false;
  bool _mapFailed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
      _ambient.value = 0.25;
    } else {
      _intro.forward();
      _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _ambient.dispose();
    super.dispose();
  }

  /// Shared slow drift so the basemap and map-anchored pins stay glued.
  Widget _drifting(Widget child) => AnimatedBuilder(
    animation: _ambient,
    child: child,
    builder: (_, child) {
      final a = _ambient.value * math.pi * 2;
      return Transform.translate(
        offset: Offset(math.sin(a) * 18, math.cos(a * 0.8) * 12),
        child: Transform.scale(scale: 1.18, child: child),
      );
    },
  );

  void _onTileError() {
    if (!mounted || _mapFailed) return;
    setState(() => _mapFailed = true);
  }

  @override
  Widget build(BuildContext context) {
    final overlay = RepaintBoundary(
      child: CustomPaint(
        painter: _BackdropPainter(
          _Layer.overlay,
          intro: _intro,
          ambient: _ambient,
          contours: false,
        ),
      ),
    );

    return ExcludeSemantics(
      child: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Warm NomadMingle-style ground (with topographic contours fallback).
            RepaintBoundary(
              child: CustomPaint(
                painter: _BackdropPainter(
                  _Layer.ground,
                  intro: _intro,
                  ambient: _ambient,
                  contours: _mapFailed,
                ),
              ),
            ),
            if (!_mapFailed)
              ClipRect(
                child: RepaintBoundary(
                  child: _drifting(
                    FlutterMap(
                      options: const MapOptions(
                        initialCenter: _kMapCenter,
                        initialZoom: _kMapZoom,
                        interactionOptions: InteractionOptions(
                          flags: InteractiveFlag.none,
                        ),
                      ),
                      children: [
                        Opacity(
                          opacity: 0.92,
                          child: MontfortBasemapLayer(
                            userAgentPackageName:
                                'com.montfortnagpur.parent_app',
                            onTileError: _onTileError,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            // Soft sand veils so the crest and login card pop cleanly.
            const _Washes(),
            // Pins & dashed route belong to the map, so they drift with it.
            _mapFailed ? overlay : _drifting(overlay),
          ],
        ),
      ),
    );
  }
}

/// Soft NomadMingle-style sand/sky washes keeping the logo and form readable.
class _Washes extends StatelessWidget {
  const _Washes();

  static const _sand = Color(0xFFF6F1E7);

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Radial clearing around the Montfort crest at the upper-middle area.
          Align(
            alignment: const Alignment(0, -0.52),
            child: FractionallySizedBox(
              widthFactor: 1.12,
              child: AspectRatio(
                aspectRatio: 1.25,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        _sand.withValues(alpha: 0.92),
                        _sand.withValues(alpha: 0.78),
                        _sand.withValues(alpha: 0),
                      ],
                      stops: const [0, 0.48, 1],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Vertical fade: gentle top veil, clear map band, soft bottom fade.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.14, 0.46, 0.80, 1.0],
                colors: [
                  _sand.withValues(alpha: 0.52),
                  _sand.withValues(alpha: 0.06),
                  _sand.withValues(alpha: 0.12),
                  _sand.withValues(alpha: 0.84),
                  _sand.withValues(alpha: 0.95),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _Layer { ground, overlay }

class _StopPin {
  const _StopPin(
    this.lat,
    this.lng,
    this.color,
    this.icon,
    this.size,
    this.delay,
  );

  final double lat;
  final double lng;
  final Color color;
  final IconData icon;
  final double size;
  final double delay;
}

/// Camera shared by FlutterMap and painted pins so pins stay glued to Nagpur.
const _kMapZoom = 12.9;
const _kMapCenter = LatLng(
  NagpurDemoRoute.schoolLat + 0.015,
  NagpurDemoRoute.schoolLng + 0.020,
);

Offset _world(double lat, double lng) {
  final world = 256 * math.pow(2, _kMapZoom).toDouble();
  final x = (lng + 180) / 360 * world;
  final sinLat = math.sin(lat * math.pi / 180);
  final y =
      (0.5 - math.log((1 + sinLat) / (1 - sinLat)) / (4 * math.pi)) * world;
  return Offset(x, y);
}

Offset _screenOf(double lat, double lng, Size size) {
  final c = _world(_kMapCenter.latitude, _kMapCenter.longitude);
  final p = _world(lat, lng);
  return Offset(
    size.width / 2 + (p.dx - c.dx),
    size.height / 2 + (p.dy - c.dy),
  );
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(
    this.layer, {
    required this.intro,
    required this.ambient,
    required this.contours,
  }) : super(repaint: Listenable.merge([intro, ambient]));

  final _Layer layer;
  final Animation<double> intro;
  final Animation<double> ambient;
  final bool contours;

  static const _sand = Color(0xFFF6F1E7);
  static const _mint = Color(0xFFE3F0EB);

  // Real Nagpur landmarks along Bus 04's corridor.
  static const _pins = <_StopPin>[
    _StopPin(
      21.1165,
      79.0480,
      Color(0xFFD97706), // Montfort School (gold)
      Icons.school_rounded,
      36,
      0.00,
    ),
    _StopPin(
      21.1268,
      79.0588,
      Color(0xFF0E7490), // Ambazari Lake
      Icons.water_rounded,
      28,
      0.12,
    ),
    _StopPin(
      21.1384,
      79.0705,
      MontfortColors.royalBlue, // Dharampeth
      Icons.directions_bus_rounded,
      32,
      0.24,
    ),
    _StopPin(
      21.1465,
      79.0835,
      Color(0xFF15803D), // Civil Lines
      Icons.park_rounded,
      28,
      0.36,
    ),
    _StopPin(
      21.1458,
      79.0882,
      Color(0xFF4338CA), // Sitabuldi
      Icons.location_on_rounded,
      30,
      0.48,
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = ambient.value;
    final tau = math.pi * 2;
    if (layer == _Layer.ground) {
      _ground(canvas, size, t, tau);
    } else {
      _overlay(canvas, size, t, tau);
    }
  }

  void _ground(Canvas canvas, Size size, double t, double tau) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_sand, _sand, _mint],
          stops: [0, 0.5, 1],
        ).createShader(Offset.zero & size),
    );

    if (!contours) return;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    _contours(
      canvas,
      Offset(w * 1.02, h * 0.02),
      w * 0.42,
      10,
      t * tau,
      1,
      ring,
      0.09,
    );
    _contours(
      canvas,
      Offset(-w * 0.02, h * 0.97),
      w * 0.52,
      12,
      t * tau,
      -1,
      ring,
      0.09,
    );
  }

  void _contours(
    Canvas canvas,
    Offset c,
    double maxR,
    int rings,
    double phase,
    double dir,
    Paint paint,
    double alpha,
  ) {
    for (var k = 1; k <= rings; k++) {
      final r0 = maxR * k / rings;
      final path = Path();
      const steps = 72;
      for (var s = 0; s <= steps; s++) {
        final a = s / steps * math.pi * 2;
        final wob =
            1 +
            0.07 * math.sin(3 * a + k * 0.55 + dir * phase) +
            0.045 * math.sin(5 * a - k * 0.4 - dir * phase * 1.3);
        final r = r0 * wob;
        final pt = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
        s == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      final a = alpha * (0.6 + 0.4 * (1 - k / rings));
      canvas.drawPath(
        path,
        paint..color = MontfortColors.royalBlue.withValues(alpha: a),
      );
    }
  }

  void _overlay(Canvas canvas, Size size, double t, double tau) {
    Offset at(_StopPin p) => _screenOf(p.lat, p.lng, size);

    final routeP = Curves.easeInOutCubic.transform(
      ((intro.value - 0.35) / 0.50).clamp(0.0, 1.0),
    );
    final s0 = at(_pins[0]);
    final s1 = at(_pins[1]);
    final s2 = at(_pins[2]);
    final s3 = at(_pins[3]);
    final s4 = at(_pins[4]);

    final route = Path()
      ..moveTo(s0.dx, s0.dy)
      ..quadraticBezierTo(
        (s0.dx + s1.dx) / 2 - 22,
        (s0.dy + s1.dy) / 2,
        s1.dx,
        s1.dy,
      )
      ..quadraticBezierTo(
        (s1.dx + s2.dx) / 2 + 20,
        (s1.dy + s2.dy) / 2 - 12,
        s2.dx,
        s2.dy,
      )
      ..quadraticBezierTo(
        (s2.dx + s3.dx) / 2 - 12,
        (s2.dy + s3.dy) / 2 - 18,
        s3.dx,
        s3.dy,
      )
      ..quadraticBezierTo(
        (s3.dx + s4.dx) / 2 + 8,
        (s3.dy + s4.dy) / 2 + 12,
        s4.dx,
        s4.dy,
      );

    _dashed(canvas, route, routeP);
    if (routeP >= 0.99) {
      _movingBus(canvas, route, t);
    }

    for (var i = 0; i < _pins.length; i++) {
      final p = _pins[i];
      final local = ((intro.value - p.delay) / 0.30).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final pop = Curves.easeOutBack.transform(local);
      final base = at(p);
      final bob = math.sin((t * 2 + i * 0.37) * tau) * 3;
      final r = (t * 2 + i * 0.29) % 1.0;

      // Ground ripple ring
      canvas.drawOval(
        Rect.fromCenter(
          center: base.translate(0, 2),
          width: p.size * (0.7 + 1.8 * r),
          height: p.size * (0.7 + 1.8 * r) * 0.38,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = p.color.withValues(alpha: 0.35 * (1 - r) * local),
      );
      _pin(
        canvas,
        base.translate(0, bob),
        p.size * pop,
        p.color,
        p.icon,
        local,
      );
    }
  }

  void _dashed(Canvas canvas, Path path, double progress) {
    if (progress <= 0) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..color = MontfortColors.royalBlue.withValues(alpha: 0.45);
    for (final PathMetric m in path.computeMetrics()) {
      final end = m.length * progress;
      var d = 0.0;
      while (d < end) {
        final seg = math.min(7.0, end - d);
        canvas.drawPath(m.extractPath(d, d + seg), paint);
        d += 14;
      }
    }
  }

  void _movingBus(Canvas canvas, Path path, double t) {
    final metrics = path.computeMetrics().toList();
    final total = metrics.fold<double>(0, (a, m) => a + m.length);
    var at = (t * 2 % 1.0) * total;
    for (final m in metrics) {
      if (at <= m.length) {
        final tan = m.getTangentForOffset(at);
        if (tan != null) {
          final c = tan.position;
          canvas.drawCircle(
            c,
            13,
            Paint()..color = MontfortColors.royalBlue.withValues(alpha: 0.22),
          );
          canvas.drawCircle(c, 8.5, Paint()..color = Colors.white);
          canvas.drawCircle(c, 6.5, Paint()..color = MontfortColors.royalBlue);
          final icon = Icons.directions_bus_rounded;
          final tp = TextPainter(
            text: TextSpan(
              text: String.fromCharCode(icon.codePoint),
              style: TextStyle(
                fontFamily: icon.fontFamily,
                package: icon.fontPackage,
                fontSize: 8.5,
                color: Colors.white,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
        }
        return;
      }
      at -= m.length;
    }
  }

  void _pin(
    Canvas canvas,
    Offset tip,
    double size,
    Color color,
    IconData icon,
    double a,
  ) {
    if (size <= 0.5) return;
    final r = size * 0.44;
    final cy = tip.dy - size * 0.78;
    final body = Path()
      ..moveTo(tip.dx, tip.dy)
      ..cubicTo(
        tip.dx - r * 1.35,
        cy + r * 0.9,
        tip.dx - r * 1.15,
        cy - r * 0.2,
        tip.dx - r,
        cy,
      )
      ..arcToPoint(Offset(tip.dx + r, cy), radius: Radius.circular(r))
      ..cubicTo(
        tip.dx + r * 1.15,
        cy - r * 0.2,
        tip.dx + r * 1.35,
        cy + r * 0.9,
        tip.dx,
        tip.dy,
      )
      ..close();
    canvas.drawShadow(body, Colors.black.withValues(alpha: 0.32 * a), 3, false);
    canvas.drawPath(body, Paint()..color = color.withValues(alpha: a));
    final centre = Offset(tip.dx, cy);
    canvas.drawCircle(
      centre,
      r * 0.7,
      Paint()..color = Colors.white.withValues(alpha: a),
    );
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: r * 0.95,
          color: color.withValues(alpha: a),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, centre - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.contours != contours;
}
