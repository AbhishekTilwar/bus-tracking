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
        ClipOval(
          child: SizedBox(
            width: size,
            height: size,
            child: Image.asset(
              'assets/montfort_school_logo.jpg',
              package: 'bus_tracking_core',
              fit: BoxFit.cover,
            ),
          ),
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
