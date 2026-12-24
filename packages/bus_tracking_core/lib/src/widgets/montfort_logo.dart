import 'package:flutter/material.dart';

import '../theme/montfort_theme.dart';

/// Custom vector emblem for Montfort School Nagpur.
class MontfortLogo extends StatelessWidget {
  const MontfortLogo({super.key, this.size = 96, this.showLabel = false});

  final double size;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [MontfortColors.royalBlue, MontfortColors.deepRoyal],
            ),
            boxShadow: [
              BoxShadow(
                color: MontfortColors.royalBlue.withValues(alpha: 0.28),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
            border: Border.all(
              color: MontfortColors.skyBlue.withValues(alpha: 0.7),
              width: 3,
            ),
          ),
          child: CustomPaint(painter: _MontfortCrestPainter()),
        ),
        if (showLabel) ...[
          const SizedBox(height: 12),
          const Text(
            'MONTFORT SCHOOL',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
              color: MontfortColors.deepRoyal,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'NAGPUR',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 3.2,
              color: MontfortColors.royalBlue,
            ),
          ),
        ],
      ],
    );
  }
}

class _MontfortCrestPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.36;

    // Shield outline
    final shieldPath = Path()
      ..moveTo(cx, cy - r)
      ..lineTo(cx + r * 0.85, cy - r * 0.58)
      ..lineTo(cx + r * 0.75, cy + r * 0.22)
      ..quadraticBezierTo(cx, cy + r * 1.05, cx, cy + r * 1.05)
      ..quadraticBezierTo(cx, cy + r * 1.05, cx - r * 0.75, cy + r * 0.22)
      ..lineTo(cx - r * 0.85, cy - r * 0.58)
      ..close();

    final shieldFill = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;
    final shieldStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.032;

    canvas.drawPath(shieldPath, shieldFill);
    canvas.drawPath(shieldPath, shieldStroke);

    // Stylized "M" crest in gold & white
    final mPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final mPath = Path()
      ..moveTo(cx - r * 0.45, cy + r * 0.35)
      ..lineTo(cx - r * 0.45, cy - r * 0.25)
      ..lineTo(cx, cy + r * 0.12)
      ..lineTo(cx + r * 0.45, cy - r * 0.25)
      ..lineTo(cx + r * 0.45, cy + r * 0.35);

    canvas.drawPath(mPath, mPaint);

    // Star / Beacon dot above M
    final starPaint = Paint()
      ..color = MontfortColors.goldAccent
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, cy - r * 0.52), size.width * 0.055, starPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
