import 'package:flutter/material.dart';

import '../data.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';
import 'book_details_screen.dart';
import 'add_book_screen.dart';
import 'main_shell.dart';
import 'quote_of_day_screen.dart';
import 'verify_email.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final active = state.loans.where((l) => l.borrowed && !l.returned).toList()
          ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
        final loan = active.isEmpty ? null : active.first;
        final pending = state.received.where((r) => r.state == RequestState.pending).toList();
        final genres = state.genres.take(2).join(' & ');
        final now = DateTime.now();
        final fresh = loan == null && pending.isEmpty && state.myBooks.isEmpty && state.sent.isEmpty;
        return SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(pagePadding(context), 16, pagePadding(context), bottomClearance(context)),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${weekdayShort(now)} ${now.day} ${monthShort(now)}'.toUpperCase(),
                            style: AppText.overline(size: 13.5)),
                        const SizedBox(height: 6),
                        Text('Hi ${state.firstName},\nwhat\'s next?', style: AppText.display(size: 38)),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => ShellController.go(4),
                    child: Avatar(
                      name: state.userName,
                      size: 64,
                      ring: AppColors.ochre,
                      imageId: state.user?.avatarId,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              SearchBox(
                hint: 'Search books, authors, topics',
                readOnly: true,
                onTap: () => ShellController.go(1),
              ),
              const SizedBox(height: 18),
              if (!state.emailVerified) ...[const VerifyEmailCard(), const SizedBox(height: 16)],
              if (loan != null) ...[_DueCard(loan: loan), const SizedBox(height: 16)],
              if (pending.isNotEmpty) ...[_WantsCard(requests: pending), const SizedBox(height: 18)],
              if (fresh) ...[const _StartCard(), const SizedBox(height: 18)],
              const _QuoteCard(),
              SectionTitle(
                'Picks for you',
                trailing: Text(
                  genres.isEmpty ? '' : 'you like $genres',
                  style: AppText.sans(size: 14.5, color: AppColors.inkSoft),
                ),
              ),
              if (state.picks.isEmpty)
                Text('No book is free to borrow right now. Check back soon.', style: AppText.hint())
              else
              SizedBox(
                height: 210,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: state.picks.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 16),
                  itemBuilder: (context, i) {
                    final b = state.picks[i];
                    return GestureDetector(
                      onTap: () => openBook(context, b),
                      child: SizedBox(
                        width: 124,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            BookCover(book: b, width: 124, height: 164),
                            const SizedBox(height: 8),
                            Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.sans(size: 14, weight: FontWeight.w600)),
                            Text(b.owner, style: AppText.sans(size: 12.5, color: AppColors.inkSoft)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DueCard extends StatelessWidget {
  final Loan loan;
  const _DueCard({required this.loan});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => ShellController.go(2, requests: 2),
      child: Container(
        height: 106,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(colors: [Color(0xFFC98A33), Color(0xFFDCA54D)]),
          boxShadow: [BoxShadow(color: AppColors.ochre.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              left: -40,
              top: -50,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.1)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                children: [
                  BookCover(book: loan.book, width: 58, height: 84, radius: 3),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('DUE ${loan.due} · ${loan.otherFirst.toUpperCase()}',
                            style: AppText.overline(color: AppColors.walnut, size: 13)),
                        const SizedBox(height: 4),
                        Text(loan.book.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.serif(size: 24, weight: FontWeight.w700, color: AppColors.walnut)),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 50,
                    margin: const EdgeInsets.symmetric(horizontal: 14),
                    color: AppColors.walnut.withValues(alpha: 0.3),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('${loan.daysLeft.abs()}',
                          style: AppText.serif(size: 30, weight: FontWeight.w700, color: AppColors.walnut, height: 1)),
                      Text(
                        loan.daysLeft < 0 ? 'LATE' : (loan.daysLeft == 1 ? 'DAY' : 'DAYS'),
                        style: AppText.overline(color: loan.daysLeft < 0 ? AppColors.brick : AppColors.walnut, size: 12.5),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WantsCard extends StatelessWidget {
  final List<BookRequest> requests;
  const _WantsCard({required this.requests});

  @override
  Widget build(BuildContext context) {
    final names = requests.map((r) => r.person.split(' ').first).toSet().join(' and ');
    final n = requests.length;
    return Material(
      color: AppColors.walnut,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => ShellController.go(2, requests: 0),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              SizedBox(
                width: 72,
                height: 42,
                child: Stack(
                  children: [
                    for (var i = 0; i < requests.length.clamp(0, 2); i++)
                      Positioned(
                        left: i * 28.0,
                        child: Avatar(name: requests[i].person, size: 42, imageId: requests[i].personRef.avatarId),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '$n student${n == 1 ? '' : 's'} want${n == 1 ? 's' : ''} your books',
                        style: AppText.sans(size: 17.5, weight: FontWeight.w700, color: const Color(0xFFF5EADB)),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text('$names · answer in one tap',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.sans(size: 14, color: const Color(0xFFBFAE98))),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFFBFAE98)),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard();

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final saved = state.dailySaved;
    final daily = state.daily;
    if (daily == null) return const SizedBox.shrink();
    void open() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const QuoteOfDayScreen()));
    return GestureDetector(
      onTap: open,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.parchment,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFD5BE98), width: 1.5),
          boxShadow: [BoxShadow(color: AppColors.walnut.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            const Positioned(left: 0, top: 0, bottom: 0, width: 5, child: ColoredBox(color: AppColors.ochre)),
            Positioned(
              right: -40,
              top: -50,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFD5BE98), width: 1.5),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 20, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('“', style: AppText.serif(size: 26, weight: FontWeight.w700, color: AppColors.cocoa, height: 0.6)),
                      const SizedBox(width: 6),
                      Expanded(child: Text('QUOTE OF THE DAY', style: AppText.overline(color: AppColors.cocoa, size: 14))),
                      Text(dayMonth(daily.date), style: AppText.sans(size: 13.5, color: AppColors.inkSoft)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    daily.text,
                    style: AppText.serif(size: 22, weight: FontWeight.w400, style: FontStyle.italic, height: 1.45),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(daily.author, style: AppText.sans(size: 14.5, weight: FontWeight.w600, color: AppColors.ink)),
                            const SizedBox(height: 2),
                            Text(daily.workLine,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.sans(size: 14.5, color: AppColors.inkSoft)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          final wasSaved = state.dailySaved;
                          await state.toggleDailySaved();
                          if (context.mounted && state.dailySaved != wasSaved) {
                            showToast(context, state.dailySaved ? 'Saved to' : 'Removed from',
                                emphasis: 'My shelf › Quotes.');
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          decoration: BoxDecoration(
                            color: saved ? AppColors.cocoa : AppColors.field,
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: saved ? AppColors.cocoa : const Color(0xFFC9AE86), width: 1.5),
                          ),
                          child: Text(
                            saved ? 'Saved' : 'Save',
                            style: AppText.sans(
                              size: 16,
                              weight: FontWeight.w600,
                              color: saved ? Colors.white : AppColors.ink,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: open,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(color: AppColors.cocoa, shape: BoxShape.circle),
                          child: const Icon(Icons.chevron_right_rounded, color: Color(0xFFF5EADB)),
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
    );
  }
}

/// First steps for an account with nothing going on yet.
class _StartCard extends StatelessWidget {
  const _StartCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('YOUR SHELF IS EMPTY', style: AppText.overline(color: AppColors.cocoa, size: 13)),
          const SizedBox(height: 6),
          Text('Borrow a book, or add one of yours to the shelf.',
              style: AppText.serif(size: 20, weight: FontWeight.w700, height: 1.3)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlineBtn(
                  label: 'Find a book',
                  height: 52,
                  onPressed: () => ShellController.go(1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryButton(
                  label: 'Add a book',
                  height: 52,
                  onPressed: () => openAddBook(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
