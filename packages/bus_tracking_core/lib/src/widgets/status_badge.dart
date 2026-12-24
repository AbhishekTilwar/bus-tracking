import 'package:flutter/material.dart';

import '../theme/montfort_theme.dart';
import 'motion_widgets.dart';

enum StatusTone { success, warning, danger, info, neutral }

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    this.pulse = false,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;
  final bool pulse;

  Color get _fg {
    switch (tone) {
      case StatusTone.success:
        return MontfortColors.successGreen;
      case StatusTone.warning:
        return MontfortColors.warningAmber;
      case StatusTone.danger:
        return MontfortColors.dangerRed;
      case StatusTone.info:
        return MontfortColors.royalBlue;
      case StatusTone.neutral:
        return MontfortColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: _fg, shape: BoxShape.circle),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _fg.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: _fg),
            const SizedBox(width: 6),
          ] else ...[
            pulse && tone == StatusTone.success
                ? AnimatedPulseBeacon(color: _fg, size: 16, child: dot)
                : dot,
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              color: _fg,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
