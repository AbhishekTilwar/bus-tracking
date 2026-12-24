import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class DriverLoginScreen extends StatefulWidget {
  const DriverLoginScreen({
    super.key,
    required this.config,
    required this.onAuthenticated,
  });

  final AppConfig config;
  final void Function(String driverId) onAuthenticated;

  @override
  State<DriverLoginScreen> createState() => _DriverLoginScreenState();
}

class _DriverLoginScreenState extends State<DriverLoginScreen> {
  final _emailController = TextEditingController(
    text: 'driver@montfortnagpur.edu.in',
  );
  final _passwordController = TextEditingController(text: 'Montfort@123');
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      if (widget.config.demoMode && !widget.config.useFirebaseEmulator) {
        widget.onAuthenticated(DemoBusTrackingRepository.demoDriverId);
        return;
      }

      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      final uid = cred.user?.uid;
      if (uid == null) {
        throw Exception('Authentication failed. Please try again.');
      }
      widget.onAuthenticated(uid);
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message ?? 'Invalid driver credentials.');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const MontfortMapLoginBackdrop(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const MontfortLogo(size: 88, showLabel: true),
                      const SizedBox(height: 24),
                      Card(
                        color: Colors.white.withValues(alpha: 0.94),
                        elevation: 6,
                        shadowColor: MontfortColors.royalBlue.withValues(
                          alpha: 0.14,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Driver Sign In',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Sign in with your assigned Montfort School Nagpur driver account.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 20),
                              TextField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                  labelText: 'Driver Email',
                                  prefixIcon: Icon(Icons.badge_outlined),
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: _passwordController,
                                obscureText: true,
                                decoration: const InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: Icon(Icons.lock_outline),
                                ),
                              ),
                              if (_error != null) ...[
                                const SizedBox(height: 14),
                                Text(
                                  _error!,
                                  style: const TextStyle(
                                    color: MontfortColors.dangerRed,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 20),
                              ElevatedButton.icon(
                                key: const Key('driver_login_button'),
                                onPressed: _submitting ? null : _signIn,
                                icon: _submitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.directions_bus_rounded),
                                label: Text(
                                  widget.config.demoMode &&
                                          !widget.config.useFirebaseEmulator
                                      ? 'Continue in Demo Mode'
                                      : 'Sign In as Driver',
                                ),
                              ),
                            ],
                          ),
                        ),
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
