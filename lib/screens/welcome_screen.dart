import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'login_screen.dart';
import 'signup_screen.dart';

final _showcase = {
  'cheese': Book.showcase('cheese', 'Who Moved My Cheese?', 'Spencer Johnson', 0xFFF0EDE6),
  'digital': Book.showcase('digital', 'Digital Minimalism', 'Cal Newport', 0xFFD4E6F0),
  'worry': Book.showcase('worry', 'Stop Worrying and Start Living', 'Dale Carnegie', 0xFFD93A2C),
  'atomic': Book.showcase('atomic', 'Atomic Habits', 'James Clear', 0xFFEFE7D6),
  'vertueux': Book.showcase('vertueux', 'Les vertueux', 'Yasmina Khadra', 0xFFC6AE90),
};

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: WoodBackground(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, c) {
                if (c.maxWidth >= kWideBreakpoint) return _wide(context, c);
                return _narrow(context, c);
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Phones: everything fits on one screen; the book stage takes whatever
  /// height is left. Only very short screens fall back to scrolling.
  Widget _narrow(BuildContext context, BoxConstraints c) {
    final pad = c.maxWidth < 360 ? 20.0 : 32.0;
    final fits = c.maxHeight >= 600;
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        const BrandMark(color: Color(0xFFF3E7D3), size: 22),
        const SizedBox(height: 8),
        if (fits) const Expanded(child: _Stage()) else const SizedBox(height: 230, child: _Stage()),
        const SizedBox(height: 12),
        _Pitch(width: c.maxWidth - 2 * pad, compact: c.maxHeight < 720),
        const SizedBox(height: 8),
      ],
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: pad),
          child: fits ? column : SingleChildScrollView(child: column),
        ),
      ),
    );
  }

  /// Tablets & desktops: books on the left, pitch on the right.
  Widget _wide(BuildContext context, BoxConstraints c) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BrandMark(color: Color(0xFFF3E7D3), size: 24),
              Expanded(
                child: Row(
                  children: [
                    const Expanded(flex: 11, child: Padding(padding: EdgeInsets.all(24), child: _Stage())),
                    const SizedBox(width: 48),
                    Expanded(
                      flex: 9,
                      child: Center(
                        child: SingleChildScrollView(child: _Pitch(width: 460, compact: c.maxHeight < 640)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pitch extends StatelessWidget {
  final double width;
  final bool compact;
  const _Pitch({required this.width, required this.compact});

  @override
  Widget build(BuildContext context) {
    final headline = (width * 0.12).clamp(32.0, compact ? 40.0 : 46.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            style: AppText.display(size: headline, color: const Color(0xFFF8EEDD)),
            children: [
              const TextSpan(text: 'Books go '),
              TextSpan(
                text: 'round',
                style: AppText.display(size: headline, color: AppColors.ochre).copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.ochre.withValues(alpha: 0.6),
                  decorationThickness: 2.5,
                ),
              ),
              const TextSpan(text: '\non campus.'),
            ],
          ),
        ),
        SizedBox(height: compact ? 10 : 16),
        Text(
          'Borrow what you need from other students, lend what '
          'sits on your shelf, keep the lines you love.',
          style: AppText.sans(size: compact ? 15.5 : 17, color: const Color(0xFFD9C9B2), height: 1.55),
        ),
        SizedBox(height: compact ? 18 : 26),
        PrimaryButton(
          label: 'Create an account',
          color: AppColors.ochre,
          textColor: AppColors.walnut,
          height: compact ? 56 : 64,
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SignUpScreen())),
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen())),
            child: Text(
              'I already have an account',
              style: AppText.sans(size: 17, weight: FontWeight.w600, color: const Color(0xFFEADBC4)),
            ),
          ),
        ),
      ],
    );
  }
}

/// The pile of tilted books. Scales to whatever box it is given.
class _Stage extends StatelessWidget {
  const _Stage();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final h = c.maxHeight;
      final u = math.min(c.maxWidth, h * 0.98); // the pile's width
      final x0 = (c.maxWidth - u) / 2;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          _Tilted(left: x0 - 6, top: h * 0.22, angle: -0.06, book: _showcase['cheese']!, width: u * 0.27),
          _Tilted(left: x0 + u * 0.27, top: h * 0.02, angle: 0.03, book: _showcase['digital']!, width: u * 0.35),
          _Tilted(left: x0 + u * 0.66, top: h * 0.12, angle: 0.06, book: _showcase['worry']!, width: u * 0.25),
          _Tilted(left: x0 + u * 0.03, top: h * 0.54, angle: 0.03, book: _showcase['atomic']!, width: u * 0.3),
          _Tilted(left: x0 + u * 0.5, top: h * 0.6, angle: 0.04, book: _showcase['vertueux']!, width: u * 0.27),
        ],
      );
    });
  }
}

class _Tilted extends StatelessWidget {
  final double left;
  final double top;
  final double angle;
  final double width;
  final Book book;
  const _Tilted({required this.left, required this.top, required this.angle, required this.book, required this.width});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: top,
      child: Transform.rotate(
        angle: angle,
        child: BookCover(book: book, width: width, radius: 6),
      ),
    );
  }
}
