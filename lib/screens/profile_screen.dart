import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_error.dart';
import '../data.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';
import 'add_book_screen.dart';
import 'book_details_screen.dart';
import 'main_shell.dart';
import 'signup_screen.dart' show yearsOfStudy;

part 'profile_photo.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final mine = state.myBooks;
        return SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(pagePadding(context), 16, pagePadding(context), bottomClearance(context)),
            children: [
              Row(
                children: [
                  Expanded(child: Text('Profile', style: AppText.display(size: 40))),
                  IconButton(
                    tooltip: 'Edit profile',
                    onPressed: () => showEditProfile(context),
                    icon: const Icon(Icons.edit_outlined, color: AppColors.inkSoft),
                  ),
                  IconButton(
                    tooltip: 'Log out',
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: AppColors.paper,
                          title: Text('Log out?', style: AppText.serif(size: 22, weight: FontWeight.w700)),
                          content: Text('Your books, quotes and requests stay saved on your account.',
                              style: AppText.sans(size: 15.5, color: AppColors.inkSoft, height: 1.5)),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Stay')),
                            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log out')),
                          ],
                        ),
                      );
                      if (ok == true) await state.logOut();
                    },
                    icon: const Icon(Icons.logout_rounded, color: AppColors.inkSoft),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _CampusCard(state: state),
              SectionTitle(
                'My books',
                trailing: GestureDetector(
                  onTap: () => openAddBook(context),
                  child: Text('+ Add a book', style: AppText.sans(size: 16, weight: FontWeight.w700, color: AppColors.cocoa)),
                ),
              ),
              if (mine.isEmpty)
                Text('You haven’t added a book yet. Add one and it shows up here and on Search.',
                    style: AppText.hint()),
              for (final b in mine)
                BookRow(
                  book: b,
                  subtitle: '${b.author} · You',
                  tag: tagForBook(b),
                  onTap: () => openBook(context, b),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CampusCard extends StatelessWidget {
  final AppState state;
  const _CampusCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final lentOut = state.loans.where((l) => !l.borrowed && !l.returned).length;
    final user = state.user!;
    final light = const Color(0xFFF3E7D3);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.walnut,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: _StripePainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  BrandMark(color: light, size: 18),
                  const Spacer(),
                  Text('CAMPUS CARD', style: AppText.overline(color: AppColors.ochre, size: 13)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PhotoButton(state: state),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 10),
                        Text(state.userName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.serif(size: 27, weight: FontWeight.w700, color: light)),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text('${user.year} · since ${monthShort(user.createdAt)} ${user.createdAt.year}',
                              style: AppText.sans(size: 14, color: const Color(0xFFBFAE98))),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _stat('${state.myBooks.length}', 'shared', light),
                    _stat('$lentOut', 'lent out', light),
                    _stat('${state.quotes.length}', 'quotes', light),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(height: 40, width: 240, child: CustomPaint(painter: _BarcodePainter(light, user.number))),
              const SizedBox(height: 8),
              Text(user.cardNumber, style: AppText.sans(size: 13.5, color: const Color(0xFFBFAE98), letterSpacing: 3)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(String n, String label, Color light) => Text.rich(
        TextSpan(children: [
          TextSpan(text: n, style: AppText.sans(size: 16, weight: FontWeight.w800, color: const Color(0xFFE9B868))),
          TextSpan(text: ' $label', style: AppText.sans(size: 14.5, color: light)),
        ]),
      );
}

class _StripePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 9;
    for (double x = -size.height; x < size.width; x += 26) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BarcodePainter extends CustomPainter {
  final Color color;
  final int seed;
  _BarcodePainter(this.color, this.seed);

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    final p = Paint()..color = color;
    double x = 0;
    while (x < size.width) {
      final w = [2.0, 3.0, 5.0][rnd.nextInt(3)];
      final h = size.height * (rnd.nextBool() ? 1 : 0.72);
      canvas.drawRect(Rect.fromLTWH(x, size.height - h, w, h), p);
      x += w + [2.0, 3.0, 4.0][rnd.nextInt(3)];
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
