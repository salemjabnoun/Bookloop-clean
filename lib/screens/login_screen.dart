import 'package:flutter/material.dart';

import '../app_error.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final state = AppState.instance;
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    setState(() {
      _emailError = RegExp(r'^\S+@\S+\.\S+$').hasMatch(email)
          ? null
          : 'Enter the email you signed up with, e.g. name@gmail.com.';
      _passwordError = _password.text.isEmpty ? 'Enter your password.' : null;
    });
    if (_emailError != null || _passwordError != null) return;
    setState(() => _busy = true);
    try {
      await state.logIn(email, _password.text);
      // The AuthGate swaps to the app and closes this page.
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.field == 'email') {
          _emailError = e.message;
        } else if (e.field == 'password') {
          _passwordError = e.message;
        } else {
          showToast(context, e.message);
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 520,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const BrandMark(),
                  ),
                  const SizedBox(height: 36),
                  Text.rich(
                    TextSpan(
                      style: AppText.display(size: 44),
                      children: [
                        const TextSpan(text: 'Welcome '),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.baseline,
                          baseline: TextBaseline.alphabetic,
                          child: Stack(
                            children: [
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 4,
                                height: 16,
                                child: Container(color: AppColors.amberBg),
                              ),
                              Text('back.', style: AppText.display(size: 44)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Log in with the address you signed up with.',
                    style: AppText.sans(size: 17, color: AppColors.inkSoft),
                  ),
                  const SizedBox(height: 28),
                  LabeledField(
                    label: 'Email',
                    hint: 'you@example.com',
                    controller: _email,
                    keyboard: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email, AutofillHints.username],
                    error: _emailError,
                    onChanged: (_) {
                      if (_emailError != null) setState(() => _emailError = null);
                    },
                  ),
                  LabeledField(
                    label: 'Password',
                    controller: _password,
                    obscure: _hide,
                    autofillHints: const [AutofillHints.password],
                    onSubmitted: (_) => _submit(),
                    error: _passwordError,
                    onChanged: (_) {
                      if (_passwordError != null) setState(() => _passwordError = null);
                    },
                    suffix: IconButton(
                      tooltip: _hide ? 'Show password' : 'Hide password',
                      onPressed: () => setState(() => _hide = !_hide),
                      icon: Icon(
                        _hide ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => showResetSheet(context, _email.text.trim()),
                      child: Text(
                        'Reset my password',
                        style: AppText.sans(size: 16, weight: FontWeight.w600, color: AppColors.cocoa),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(label: _busy ? 'Logging in…' : 'Log in', onPressed: _busy ? null : _submit),
                  const SizedBox(height: 22),
                  Center(
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => const SignUpScreen()),
                      ),
                      child: Text.rich(
                        TextSpan(children: [
                          TextSpan(text: 'New to BookLoop? ', style: AppText.sans(size: 16, color: AppColors.inkSoft)),
                          TextSpan(
                            text: 'Create an account',
                            style: AppText.sans(size: 16, weight: FontWeight.w700, color: AppColors.cocoa),
                          ),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Firebase emails a link to choose a new password.
Future<void> showResetSheet(BuildContext context, String email) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ResetSheet(initialEmail: email),
  );
}

class _ResetSheet extends StatefulWidget {
  final String initialEmail;
  const _ResetSheet({required this.initialEmail});

  @override
  State<_ResetSheet> createState() => _ResetSheetState();
}

class _ResetSheetState extends State<_ResetSheet> {
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _sent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (_sent) {
      Navigator.of(context).pop();
      return;
    }
    final email = _email.text.trim();
    if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(email)) {
      setState(() => _error = 'Enter the email you signed up with.');
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      await AppState.instance.requestPasswordReset(email);
      if (mounted) setState(() => _sent = true);
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ResponsiveCenter(
        maxWidth: 560,
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(26, 22, 26, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Reset your password', style: AppText.serif(size: 26, weight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(
                    _sent
                        ? 'If an account uses ${_email.text.trim()}, a link to choose a new password is on its way. '
                            'Open it, pick the new password, then log in here. Check the spam folder if it is not in your inbox.'
                        : 'We email you a link to choose a new password.',
                    style: AppText.sans(size: 15, color: AppColors.inkSoft, height: 1.5),
                  ),
                  const SizedBox(height: 18),
                  if (!_sent)
                    LabeledField(
                      label: 'Email',
                      controller: _email,
                      keyboard: TextInputType.emailAddress,
                      error: _error,
                    ),
                  const SizedBox(height: 8),
                  PrimaryButton(
                    label: _busy ? 'Please wait…' : (_sent ? 'Back to log in' : 'Email me a link'),
                    onPressed: _busy ? null : _go,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
