import 'dart:async';

import 'package:flutter/material.dart';

import '../app_error.dart';

import '../data.dart';
import '../theme.dart';
import '../widgets.dart';

/// Thin two-step progress bar under the "Create account" header.
class StepBar extends StatelessWidget {
  final double progress;
  const StepBar({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progress),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => LinearProgressIndicator(
          value: v,
          minHeight: 5,
          backgroundColor: AppColors.lineSoft,
          color: AppColors.cocoa,
        ),
      ),
    );
  }
}

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

enum _EmailState { idle, checking, ok, bad, unverified }

class _SignUpScreenState extends State<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  String _year = '2nd year';
  final Map<String, String?> _errors = {};

  _EmailState _emailState = _EmailState.idle;
  String? _emailReason;
  String? _suggestion;
  String _checked = '';
  Timer? _debounce;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _emailFocus.addListener(() {
      if (!_emailFocus.hasFocus) _checkEmail();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  /// Local syntax check first, then the server looks the domain up in DNS
  /// (does "@thing" exist and accept mail?) and checks for typos.
  Future<bool> _checkEmail() async {
    final email = _email.text.trim();
    if (email.isEmpty) return false;
    if (email == _checked && _emailState != _EmailState.checking) {
      return _emailState == _EmailState.ok || _emailState == _EmailState.unverified;
    }
    final local = localEmailProblem(email);
    if (local != null) {
      setState(() {
        _checked = email;
        _emailState = _EmailState.bad;
        _emailReason = local;
        _suggestion = null;
      });
      return false;
    }
    setState(() {
      _checked = email;
      _emailState = _EmailState.checking;
    });
    try {
      final v = await AppState.instance.checkEmail(email);
      if (!mounted || _email.text.trim() != email) return false;
      setState(() {
        _emailState = v.ok ? _EmailState.ok : _EmailState.bad;
        _emailReason = v.reason;
        _suggestion = v.suggestion;
      });
      return v.ok;
    } on AppException {
      // Server unreachable: the account call will fail anyway and say so.
      if (mounted) setState(() => _emailState = _EmailState.unverified);
      return true;
    }
  }

  void _onEmailChanged(String _) {
    _debounce?.cancel();
    if (_emailState != _EmailState.idle || _errors['email'] != null) {
      setState(() {
        _emailState = _EmailState.idle;
        _errors.remove('email');
      });
    }
    _debounce = Timer(const Duration(milliseconds: 700), () {
      if (_email.text.contains('@') && _email.text.contains('.')) _checkEmail();
    });
  }

  Future<void> _continue() async {
    setState(() {
      _errors
        ..clear()
        ..addAll({
          if (_name.text.trim().split(RegExp(r'\s+')).length < 2) 'name': 'Write your first and last name.',
          if (_password.text.length < 8)
            'password': 'Add ${8 - _password.text.length} more character(s): at least 8.',
          if (_phone.text.trim().isNotEmpty && !RegExp(r'^\+?[0-9 ]{8,16}$').hasMatch(_phone.text.trim()))
            'phone': 'Write the phone number with digits only, e.g. 22 456 789.',
        });
      _busy = true;
    });
    final emailOk = await _checkEmail();
    if (!mounted) return;
    setState(() => _busy = false);
    if (!emailOk) {
      _errors['email'] = _emailReason ?? 'Check this email.';
      setState(() {});
      return;
    }
    if (_errors.isNotEmpty) return;
    final draft = SignUpDraft(
      name: _name.text.trim(),
      email: _email.text.trim(),
      password: _password.text,
      year: _year,
      phone: _phone.text.trim(),
    );
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => GenresScreen(draft: draft)));
  }

  Widget? _emailStatus() {
    final (IconData icon, Color color, String text)? row = switch (_emailState) {
      _EmailState.checking => (Icons.more_horiz_rounded, AppColors.inkSoft, 'Checking that this address can receive mail…'),
      _EmailState.ok => (Icons.check_circle_outline_rounded, AppColors.greenFg, 'This address can receive mail.'),
      _EmailState.unverified => (Icons.cloud_off_rounded, AppColors.inkSoft, 'Couldn’t verify the domain right now.'),
      _EmailState.bad when _errors['email'] == null =>
        (Icons.error_outline_rounded, AppColors.brick, _emailReason ?? 'Check this email.'),
      _ => null,
    };
    final suggestion = _suggestion;
    if (row == null && suggestion == null) return null;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (row != null && !(suggestion != null && _emailState == _EmailState.ok))
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(padding: const EdgeInsets.only(top: 1), child: Icon(row.$1, size: 16, color: row.$2)),
                const SizedBox(width: 6),
                Expanded(child: Text(row.$3, style: AppText.sans(size: 14, color: row.$2, height: 1.4))),
              ],
            ),
          if (suggestion != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Material(
                color: AppColors.amberBg,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  _email.text = suggestion;
                  _suggestion = null;
                  _checkEmail();
                },
                child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: 'Did you mean ', style: AppText.sans(size: 14, color: AppColors.amberFg)),
                  TextSpan(text: suggestion, style: AppText.sans(size: 14, weight: FontWeight.w700, color: AppColors.amberFg)),
                  TextSpan(text: '? Tap to use it.', style: AppText.sans(size: 14, color: AppColors.amberFg)),
                ])),
                ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 560,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BackHeader(title: 'Create account'),
                  const StepBar(progress: 0.5),
                  const SizedBox(height: 20),
                  Text('STEP 1 OF 2 · YOUR DETAILS', style: AppText.overline(size: 13)),
                  const SizedBox(height: 14),
                  LabeledField(
                    label: 'Full name',
                    hint: 'e.g. Lina Haddad',
                    controller: _name,
                    autofillHints: const [AutofillHints.name],
                    error: _errors['name'],
                  ),
                  LabeledField(
                    label: 'Email',
                    hint: 'you@example.com',
                    controller: _email,
                    focusNode: _emailFocus,
                    keyboard: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    helper: _emailState == _EmailState.idle ? 'Requests and due dates are sent here.' : null,
                    error: _errors['email'],
                    onChanged: _onEmailChanged,
                    below: _emailStatus(),
                  ),
                  const FieldLabel('Year of study'),
                  DropdownButtonFormField<String>(
                    initialValue: _year,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.ink),
                    style: AppText.sans(size: 17),
                    dropdownColor: AppColors.field,
                    borderRadius: BorderRadius.circular(16),
                    decoration: fieldDecoration(),
                    items: yearsOfStudy.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
                    onChanged: (v) => setState(() => _year = v ?? _year),
                  ),
                  const SizedBox(height: 14),
                  LabeledField(
                    label: 'Phone',
                    optional: true,
                    hint: '22 456 789',
                    controller: _phone,
                    keyboard: TextInputType.phone,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    helper: 'Shown only to students whose request you accept.',
                    error: _errors['phone'],
                  ),
                  LabeledField(
                    label: 'Password',
                    controller: _password,
                    obscure: true,
                    autofillHints: const [AutofillHints.newPassword],
                    helper: 'At least 8 characters.',
                    error: _errors['password'],
                  ),
                  const SizedBox(height: 10),
                  PrimaryButton(label: _busy ? 'Checking…' : 'Continue', onPressed: _busy ? null : _continue),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const yearsOfStudy = ['1st year', '2nd year', '3rd year', 'Final year', 'Master'];

/// Instant checks that need no network. Mirrors the server's rules.
String? localEmailProblem(String email) {
  final e = email.trim();
  if (!e.contains('@')) return 'An email needs an “@”, e.g. name@gmail.com.';
  final parts = e.split('@');
  if (parts.length != 2) return 'An email has exactly one “@”.';
  if (parts[0].isEmpty) return 'Add the part before the “@”.';
  if (parts[1].isEmpty) return 'Add the domain after the “@”, e.g. gmail.com.';
  if (!parts[1].contains('.')) return '“@${parts[1]}” is not a full domain. Did you mean @${parts[1]}.com?';
  final ok = RegExp(
    r"^[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+(\.[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+)*"
    r'@([A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,24}$',
  ).hasMatch(e);
  return ok ? null : 'This does not look like an email. Example: name@gmail.com';
}

/// Step 2 of sign-up (with [draft]) or "Edit genres" from the shelf.
class GenresScreen extends StatefulWidget {
  final SignUpDraft? draft;
  const GenresScreen({super.key, this.draft});

  @override
  State<GenresScreen> createState() => _GenresScreenState();
}

class _GenresScreenState extends State<GenresScreen> {
  final state = AppState.instance;
  late final Set<String> _picked = {...state.genres};
  bool _busy = false;

  bool get _signingUp => widget.draft != null;

  Future<void> _finish() async {
    setState(() => _busy = true);
    state.genres
      ..clear()
      ..addAll(_picked);
    try {
      if (_signingUp) {
        await state.signUp(widget.draft!);
        // The AuthGate takes over from here.
      } else {
        final ok = await state.saveGenres();
        if (ok && mounted) {
          Navigator.of(context).pop();
          showToast(context, 'Picks for you now follow your new genres.');
        }
      }
    } on AppException catch (e) {
      if (!mounted) return;
      if (e.field != null && e.field != 'genres') {
        // A detail from step 1 was refused (e.g. the email got taken): go back.
        Navigator.of(context).pop();
      }
      showToast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = _picked.length;
    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 560,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BackHeader(title: _signingUp ? 'Create account' : 'Favorite genres'),
                if (_signingUp) ...[
                  const StepBar(progress: 1),
                  const SizedBox(height: 20),
                  Text('STEP 2 OF 2 · YOUR TASTES', style: AppText.overline(size: 13)),
                ],
                const SizedBox(height: 12),
                Text('What do you like\nto read?', style: AppText.display(size: 36)),
                const SizedBox(height: 16),
                Text(
                  'We use your genres to fill “Picks for you” on Home. Choose at least one.',
                  style: AppText.sans(size: 17, color: AppColors.inkSoft, height: 1.55),
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 10,
                  runSpacing: 12,
                  children: [
                    for (final g in AppState.allGenres)
                      PillChip(
                        label: g,
                        selected: _picked.contains(g),
                        showCheck: true,
                        onTap: () => setState(() {
                          _picked.contains(g) ? _picked.remove(g) : _picked.add(g);
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  count == 0
                      ? 'Pick at least one genre to continue.'
                      : '$count selected${_signingUp ? ' · You can change this later in My shelf.' : ''}',
                  style: AppText.sans(size: 14.5, color: count == 0 ? AppColors.brick : AppColors.inkSoft),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: _busy
                      ? (_signingUp ? 'Creating your account…' : 'Saving…')
                      : (_signingUp ? 'Start exploring' : 'Save genres'),
                  onPressed: count == 0 || _busy ? null : _finish,
                ),
                if (_signingUp) ...[
                  const SizedBox(height: 40),
                  Container(
                    padding: const EdgeInsets.only(left: 20),
                    decoration: const BoxDecoration(
                      border: Border(left: BorderSide(color: AppColors.ochre, width: 3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '“A room without books is like a body without a soul.”',
                          style: AppText.serif(
                            size: 17,
                            weight: FontWeight.w400,
                            style: FontStyle.italic,
                            color: AppColors.inkSoft,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text('A new quote of the day waits on Home every midnight.', style: AppText.hint()),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
