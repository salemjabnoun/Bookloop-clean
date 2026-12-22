import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// The BookLoop mark: an open book inside a circular arrow.
///
/// The book is what we share; the arrow is the loop it travels — lent,
/// read, returned, lent again. Same geometry as `assets/brand/logo.svg`.
class LogoMark extends StatelessWidget {
  final double size;

  /// Use the light tile (for dark backgrounds such as the welcome screen).
  final bool light;

  const LogoMark({super.key, this.size = 32, this.light = false});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'BookLoop logo',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _LogoPainter(
          tile: light ? AppColors.paper : AppColors.walnut,
          book: light ? AppColors.walnut : AppColors.paper,
          loop: AppColors.ochre,
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  final Color tile;
  final Color book;
  final Color loop;
  _LogoPainter({required this.tile, required this.book, required this.loop});

  static const _cx = 50.0, _cy = 51.0, _r = 31.0, _stroke = 7.5;
  static const _start = -62.0, _sweep = 304.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final rad = math.pi / 180;

    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 100, 100), const Radius.circular(24)),
      Paint()..color = tile,
    );

    // The loop.
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(_cx, _cy), radius: _r),
      _start * rad,
      _sweep * rad,
      false,
      Paint()
        ..color = loop
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..strokeCap = StrokeCap.round,
    );

    // Arrow head at the end of the loop, pointing clockwise.
    final t = (_start + _sweep) * rad;
    final p = Offset(_cx + _r * math.cos(t), _cy + _r * math.sin(t));
    final tangent = Offset(-math.sin(t), math.cos(t));
    final normal = Offset(math.cos(t), math.sin(t));
    canvas.drawPath(
      Path()
        ..moveTo(p.dx + tangent.dx * 11, p.dy + tangent.dy * 11)
        ..lineTo(p.dx + normal.dx * 9 - tangent.dx, p.dy + normal.dy * 9 - tangent.dy)
        ..lineTo(p.dx - normal.dx * 9 - tangent.dx, p.dy - normal.dy * 9 - tangent.dy)
        ..close(),
      Paint()
        ..color = loop
        ..strokeJoin = StrokeJoin.round,
    );

    // The open book: two pages with curved top and bottom edges.
    final bookPaint = Paint()..color = book;
    for (final s in const [-1.0, 1.0]) {
      final path = Path();
      for (var i = 0; i <= 10; i++) {
        final u = i / 10;
        final x = 50 + s * (1.6 + 17.4 * u);
        final y = 44 - 5 * math.sin(math.pi * u * 0.9) + 1.5 * u;
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      path.lineTo(50 + s * 19, 64);
      for (var i = 10; i >= 0; i--) {
        final u = i / 10;
        path.lineTo(50 + s * (1.6 + 17.4 * u), 66.5 - 2.5 * u - 2.5 * math.sin(math.pi * u));
      }
      canvas.drawPath(path..close(), bookPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) => old.tile != tile || old.book != book || old.loop != loop;
}
