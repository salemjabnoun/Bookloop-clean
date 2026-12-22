import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';
import 'main_shell.dart';

class QuoteOfDayScreen extends StatelessWidget {
  const QuoteOfDayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final saved = state.dailySaved;
            final daily = state.daily;
            if (daily == null) {
              return const Center(child: CircularProgressIndicator(color: AppColors.cocoa));
            }
            final yesterday = daily.yesterday;
            return ResponsiveCenter(
              maxWidth: 640,
              child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              children: [
                BackHeader(
                  title: 'Quote of the day',
                  trailing: Row(children: [
                    const Icon(Icons.schedule_rounded, size: 20, color: AppColors.ink),
                    const SizedBox(width: 6),
                    Text('New at 00:00', style: AppText.sans(size: 14, color: AppColors.inkSoft)),
                  ]),
                ),
                const SizedBox(height: 6),
                _QuoteFrame(daily: daily),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: saved ? 'Saved to my quotes' : 'Save to my quotes',
                        icon: saved ? Icons.check_rounded : Icons.add_rounded,
                        height: 66,
                        onPressed: () async {
                          final was = state.dailySaved;
                          await state.toggleDailySaved();
                          if (context.mounted && was != state.dailySaved) {
                            showToast(context, state.dailySaved ? 'Saved to' : 'Removed from',
                                emphasis: 'My shelf › Quotes.');
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    OutlineBtn(
                      icon: state.dailyLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      width: 68,
                      height: 66,
                      fg: state.dailyLiked ? AppColors.brick : AppColors.ink,
                      onPressed: state.toggleDailyLiked,
                    ),
                    const SizedBox(width: 14),
                    OutlineBtn(
                      icon: Icons.ios_share_rounded,
                      width: 68,
                      height: 66,
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: '“${daily.text}” — ${daily.source}'));
                        if (context.mounted) showToast(context, 'Quote copied. Paste it anywhere to share.');
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () {
                      Navigator.of(context).popUntil((r) => r.isFirst);
                      ShellController.go(1);
                    },
                    child: Ink(
                      decoration: cardDecoration(),
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: AppColors.amberBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFE9D08E)),
                            ),
                            child: const Icon(Icons.location_on_outlined, color: AppColors.cocoa, size: 28),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Find your next book', style: AppText.sans(size: 18, weight: FontWeight.w700)),
                                Text('${daily.campusBooks} books on campus right now',
                                    style: AppText.sans(size: 14, color: AppColors.inkSoft)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded),
                        ],
                      ),
                    ),
                  ),
                ),
                SectionTitle(
                  'Yesterday',
                  trailing: GestureDetector(
                    onTap: () {
                      Navigator.of(context).popUntil((r) => r.isFirst);
                      ShellController.go(3, shelf: 1);
                    },
                    child: Text('All past quotes',
                        style: AppText.sans(size: 16, weight: FontWeight.w700, color: AppColors.cocoa)),
                  ),
                ),
                if (yesterday != null)
                Container(
                  padding: const EdgeInsets.only(left: 20),
                  decoration: const BoxDecoration(border: Border(left: BorderSide(color: AppColors.ochre, width: 3))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        yesterday.text,
                        style: AppText.serif(size: 19, weight: FontWeight.w400, style: FontStyle.italic, color: AppColors.inkSoft, height: 1.5),
                      ),
                      const SizedBox(height: 6),
                      Text('${yesterday.source}${yesterday.saved ? ' · saved to your quotes' : ''}', style: AppText.hint()),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'A new quote arrives every night at midnight (00:00), the same one for everyone on campus.',
                  style: AppText.hint(),
                ),
                const SizedBox(height: 28),
              ],
            ),
            );
          },
        ),
      ),
    );
  }
}

class _QuoteFrame extends StatelessWidget {
  final DailyQuote daily;
  const _QuoteFrame({required this.daily});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.parchment,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFCDB592), width: 1.5),
        boxShadow: [BoxShadow(color: AppColors.walnut.withValues(alpha: 0.12), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFD9C29E), width: 1.2),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFD9C29E), width: 1.2),
          ),
          child: Stack(
            children: [
              Positioned(
                right: 22,
                top: -2,
                child: CustomPaint(size: const Size(28, 46), painter: _RibbonPainter()),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.wb_sunny_outlined, size: 20, color: AppColors.ink),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(longDate(daily.date).toUpperCase(),
                            style: AppText.overline(color: AppColors.cocoa, size: 13)),
                      ),
                      const SizedBox(width: 40),
                    ]),
                    const SizedBox(height: 18),
                    Text(
                      daily.text,
                      style: AppText.serif(size: daily.text.length > 90 ? 25 : 31, weight: FontWeight.w400, style: FontStyle.italic, height: 1.45),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(width: 36, height: 2, color: const Color(0xFFB79A72), margin: const EdgeInsets.only(bottom: 12)),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(daily.author, style: AppText.sans(size: 18, weight: FontWeight.w600)),
                              Text(daily.workLine, style: AppText.sans(size: 14, color: AppColors.inkSoft)),
                            ],
                          ),
                        ),
                      ],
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

class _RibbonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height - 10)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.brick);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
