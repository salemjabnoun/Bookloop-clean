import 'package:flutter/material.dart';

import '../app_error.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';

/// Lending and borrowing need a confirmed email. Returns true when it already
/// is; otherwise explains why and lets the student confirm it on the spot.
Future<bool> ensureVerified(BuildContext context) async {
  final state = AppState.instance;
  if (state.emailVerified) return true;
  final done = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (_) => const BottomSheetFrame(child: _VerifySheet()),
  );
  return done == true && state.emailVerified;
}

/// Home reminder, shown until the address is confirmed.
class VerifyEmailCard extends StatelessWidget {
  const VerifyEmailCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.amberBg, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('CONFIRM YOUR EMAIL', style: AppText.overline(color: AppColors.amberFg, size: 13)),
          const SizedBox(height: 6),
          const _VerifySteps(),
        ],
      ),
    );
  }
}

class _VerifySheet extends StatelessWidget {
  const _VerifySheet();

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(26, 12, 26, 24),
          child: ListenableBuilder(
            listenable: state,
            builder: (context, _) {
              final verified = state.emailVerified;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 68,
                      height: 5,
                      decoration: BoxDecoration(color: const Color(0xFFCDB592), borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Icon(
                        verified ? Icons.check_circle_rounded : Icons.mark_email_unread_outlined,
                        size: 30,
                        color: verified ? AppColors.greenStrong : AppColors.cocoa,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(verified ? 'Email confirmed' : 'Confirm your email first',
                            style: AppText.serif(size: 26, weight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (verified) ...[
                    Text('You can now lend and borrow books.',
                        style: AppText.sans(size: 16, color: AppColors.inkSoft, height: 1.5)),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: PrimaryButton(label: 'Continue', onPressed: () => Navigator.pop(context, true)),
                    ),
                  ] else
                    const _VerifySteps(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The two steps: ask for the link, then wait for it to be opened.
class _VerifySteps extends StatefulWidget {
  const _VerifySteps();

  @override
  State<_VerifySteps> createState() => _VerifyStepsState();
}

class _VerifyStepsState extends State<_VerifySteps> {
  bool _sending = false;
  bool _sentAgain = false;
  String? _error;

  Future<void> _send() async {
    final again = AppState.instance.awaitingVerification;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await AppState.instance.sendVerification();
      _sentAgain = again;
    } on AppException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final waiting = state.awaitingVerification;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              waiting
                  ? '${_sentAgain ? 'A new link is on its way' : 'We sent a link'} to ${state.authEmail}. '
                      'Open it to confirm your address. Check the spam folder too.'
                  : 'You need a confirmed email to lend and borrow books. We’ll send a link to ${state.authEmail}.',
              style: AppText.sans(size: 15, color: AppColors.ink, height: 1.45),
            ),
            const SizedBox(height: 14),
            if (waiting) ...[
              Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.amberFg),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Waiting for you to open it…',
                        style: AppText.sans(size: 14.5, weight: FontWeight.w600, color: AppColors.amberFg)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            if (_error != null) ...[
              Text(_error!, style: AppText.sans(size: 14.5, color: AppColors.brick, height: 1.4)),
              const SizedBox(height: 12),
            ],
            SizedBox(
              width: double.infinity,
              child: waiting
                  ? OutlineBtn(
                      label: _sending ? 'Sending…' : 'Send it again',
                      height: 50,
                      onPressed: _sending ? null : _send,
                    )
                  : PrimaryButton(
                      label: _sending ? 'Sending…' : 'Verify my email',
                      height: 52,
                      onPressed: _sending ? null : _send,
                    ),
            ),
          ],
        );
      },
    );
  }
}
