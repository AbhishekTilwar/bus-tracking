import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/montfort_theme.dart';
import 'montfort_logo.dart';

class MontfortSplashScreen extends StatefulWidget {
  const MontfortSplashScreen({
    super.key,
    required this.appRoleTitle,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 1800),
  });

  final String appRoleTitle;
  final VoidCallback onFinished;
  final Duration duration;

  @override
  State<MontfortSplashScreen> createState() => _MontfortSplashScreenState();
}

class _MontfortSplashScreenState extends State<MontfortSplashScreen> {
  Timer? _timer;
  double _opacity = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) setState(() => _opacity = 1);
    });
    _timer = Timer(widget.duration, () {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFFFFF),
              MontfortColors.softBlueBg,
              Color(0xFFE3EEFF),
            ],
          ),
        ),
        child: SafeArea(
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 600),
            opacity: _opacity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                const MontfortLogo(size: 124, showLabel: true),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: MontfortColors.royalBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    widget.appRoleTitle,
                    style: const TextStyle(
                      color: MontfortColors.royalBlue,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Safe & Live School Transport',
                  style: TextStyle(
                    color: MontfortColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.8,
                    color: MontfortColors.royalBlue,
                  ),
                ),
                const SizedBox(height: 36),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
