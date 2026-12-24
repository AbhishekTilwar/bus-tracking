import 'package:bus_tracking_core/bus_tracking_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

enum AppRole { parent, driver }

class UnifiedLoginScreen extends StatefulWidget {
  const UnifiedLoginScreen({
    super.key,
    required this.config,
    required this.onAuthenticated,
  });

  final AppConfig config;
  final void Function(AppRole role, String id) onAuthenticated;

  @override
  State<UnifiedLoginScreen> createState() => _UnifiedLoginScreenState();
}

class _UnifiedLoginScreenState extends State<UnifiedLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(
    text: 'parent@montfortnagpur.edu.in',
  );
  final _passwordController = TextEditingController(text: 'Montfort@123');
  AppRole _role = AppRole.parent;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _selectRole(AppRole role) {
    if (_role == role) return;
    setState(() {
      _role = role;
      _error = null;
      _emailController.text = role == AppRole.parent
          ? 'parent@montfortnagpur.edu.in'
          : 'driver@montfortnagpur.edu.in';
    });
  }

  Future<void> _signIn() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      if (widget.config.demoMode && !widget.config.useFirebaseEmulator) {
        widget.onAuthenticated(
          _role,
          _role == AppRole.parent
              ? DemoBusTrackingRepository.demoParentId
              : DemoBusTrackingRepository.demoDriverId,
        );
        return;
      }

      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      final uid = credential.user?.uid;
      if (uid == null) {
        throw Exception('Authentication failed. Please try again.');
      }
      widget.onAuthenticated(_role, uid);
    } on FirebaseAuthException catch (e) {
      setState(
        () => _error =
            e.message ??
            'Invalid ${_role == AppRole.parent ? 'parent' : 'driver'} credentials.',
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isParent = _role == AppRole.parent;
    final demo = widget.config.demoMode && !widget.config.useFirebaseEmulator;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(
                          child: MontfortLogo(size: 68, showLabel: true),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Welcome back',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Sign in to continue',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: MontfortColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 22),
                        _RoleSelector(
                          selectedRole: _role,
                          onSelected: _selectRole,
                        ),
                        const SizedBox(height: 18),
                        Form(
                          key: _formKey,
                          child: AutofillGroup(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _LabeledField(
                                  label: 'Email address',
                                  controller: _emailController,
                                  hint: isParent
                                      ? 'parent@example.com'
                                      : 'driver@example.com',
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const [AutofillHints.email],
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Enter your email address.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                _LabeledField(
                                  label: 'Password',
                                  controller: _passwordController,
                                  hint: 'Enter your password',
                                  obscure: true,
                                  autofillHints: const [AutofillHints.password],
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Enter your password.';
                                    }
                                    return null;
                                  },
                                  onSubmitted: (_) => _signIn(),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: const TextStyle(
                              color: MontfortColors.dangerRed,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            key: Key(
                              isParent
                                  ? 'parent_login_button'
                                  : 'driver_login_button',
                            ),
                            onPressed: _submitting ? null : _signIn,
                            child: _submitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    demo ? 'Continue in Demo Mode' : 'Sign In',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Center(
                          child: TextButton(
                            onPressed: () {},
                            child: const Text('Forgot password?'),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          isParent
                              ? 'Parent access: track your child’s assigned bus.'
                              : 'Driver access: start and end bus trips.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: MontfortColors.textSecondary,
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
    );
  }
}

class _RoleSelector extends StatelessWidget {
  const _RoleSelector({required this.selectedRole, required this.onSelected});

  final AppRole selectedRole;
  final ValueChanged<AppRole> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: MontfortColors.softBlueBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MontfortColors.borderBlue),
      ),
      child: Row(
        children: [
          for (final role in AppRole.values)
            Expanded(
              child: InkWell(
                onTap: () => onSelected(role),
                borderRadius: BorderRadius.circular(10),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: selectedRole == role
                        ? MontfortColors.royalBlue
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        role == AppRole.parent
                            ? Icons.family_restroom_rounded
                            : Icons.directions_bus_rounded,
                        size: 19,
                        color: selectedRole == role
                            ? Colors.white
                            : MontfortColors.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        role == AppRole.parent ? 'Parent' : 'Driver',
                        style: TextStyle(
                          color: selectedRole == role
                              ? Colors.white
                              : MontfortColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LabeledField extends StatefulWidget {
  const _LabeledField({
    required this.label,
    required this.controller,
    required this.hint,
    this.obscure = false,
    this.keyboardType,
    this.autofillHints,
    this.validator,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onSubmitted;

  @override
  State<_LabeledField> createState() => _LabeledFieldState();
}

class _LabeledFieldState extends State<_LabeledField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: widget.controller,
          validator: widget.validator,
          obscureText: _hidden,
          keyboardType: widget.keyboardType,
          autofillHints: widget.autofillHints,
          textInputAction: widget.obscure
              ? TextInputAction.done
              : TextInputAction.next,
          onFieldSubmitted: widget.onSubmitted,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          decoration: InputDecoration(
            hintText: widget.hint,
            suffixIcon: widget.obscure
                ? IconButton(
                    tooltip: _hidden ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _hidden
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
