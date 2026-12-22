import 'package:flutter/material.dart';

import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'book_details_screen.dart';
import 'main_shell.dart';
import 'verify_email.dart';

class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([state, ShellController.requestsTab]),
      builder: (context, _) {
        final tab = ShellController.requestsTab.value;
        final body = switch (tab) {
          0 => _received(context, state),
          1 => _sent(context, state),
          _ => _loans(context, state),
        };
        return SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(pagePadding(context), 16, pagePadding(context), bottomClearance(context)),
            children: [
              Text('Requests', style: AppText.display(size: 40)),
              const SizedBox(height: 22),
              SegmentedTabs(
                labels: const ['Received', 'Sent', 'Loans'],
                index: tab,
                badges: {0: state.pendingReceived},
                onChanged: (i) => ShellController.requestsTab.value = i,
              ),
              const SizedBox(height: 20),
              ...body,
            ],
          ),
        );
      },
    );
  }

  List<Widget> _received(BuildContext context, AppState state) {
    if (state.received.isEmpty) return [const _Empty('No requests yet.', 'When someone asks for one of your books it shows up here.')];
    return [for (final r in state.received) _ReceivedCard(request: r)];
  }

  List<Widget> _sent(BuildContext context, AppState state) {
    if (state.sent.isEmpty) return [const _Empty('Nothing sent.', 'Find a book in Search and tap “Request this book”.')];
    return [
      for (final r in state.sent)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => openBook(context, r.book),
            child: Ink(
              decoration: cardDecoration(),
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  BookCover(book: r.book, width: 50, height: 74, radius: 3),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.book.title, style: AppText.sans(size: 18, weight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text('To ${r.person} · ${r.when}', style: AppText.sans(size: 14, color: AppColors.inkSoft)),
                        Text('${r.length} · ${r.place}', style: AppText.sans(size: 14, color: AppColors.inkSoft)),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            switch (r.state) {
                              RequestState.pending => const StatusTag('Waiting for answer', kind: TagKind.amber),
                              RequestState.accepted => const StatusTag('Accepted'),
                              RequestState.declined => const StatusTag('Declined', kind: TagKind.red),
                              RequestState.cancelled => const StatusTag('Cancelled', kind: TagKind.neutral),
                            },
                            const Spacer(),
                            if (r.state == RequestState.pending)
                              TextButton(
                                onPressed: () async {
                                  final ok = await showDialog<bool>(
                                    context: context,
                                    builder: (_) => _ConfirmDialog(
                                      title: 'Cancel this request?',
                                      body: '${r.personRef.first} will no longer see it.',
                                      confirm: 'Cancel it',
                                      destructive: true,
                                    ),
                                  );
                                  if (ok == true) state.cancelRequest(r);
                                },
                                child: Text('Cancel',
                                    style: AppText.sans(size: 15, weight: FontWeight.w600, color: AppColors.brick)),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ),
        ),
    ];
  }

  List<Widget> _loans(BuildContext context, AppState state) {
    final borrowed = state.loans.where((l) => l.borrowed && !l.returned).toList();
    final lent = state.loans.where((l) => !l.borrowed && !l.returned).toList();
    return [
      _GroupTitle('Borrowed', borrowed.length),
      if (borrowed.isEmpty) const _Empty('Nothing borrowed.', 'Books you borrow appear here with their due date.'),
      for (final l in borrowed) _LoanCard(loan: l),
      const SizedBox(height: 10),
      _GroupTitle('Lent', lent.length),
      if (lent.isEmpty) const _Empty('Nothing lent out.', 'All your books are on your shelf.'),
      for (final l in lent) _LoanCard(loan: l),
    ];
  }
}

Future<void> _confirmReturned(BuildContext context, Loan loan) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmDialog(
        title: loan.borrowed ? 'Gave it back?' : 'Got it back?',
        body: loan.borrowed
            ? 'Mark “${loan.book.title}” as handed back to ${loan.otherPerson}.'
            : 'Mark “${loan.book.title}” as returned by ${loan.otherPerson}. It goes back on your shelf.',
        confirm: 'Yes, returned',
      ),
    );
    if (ok == true && context.mounted) {
      if (await AppState.instance.markReturned(loan) && context.mounted) {
        showToast(context, loan.borrowed ? 'Thanks for bringing “${loan.book.title}” back.' : '“${loan.book.title}” is back on your shelf.');
      }
    }
}

class _GroupTitle extends StatelessWidget {
  final String title;
  final int count;
  const _GroupTitle(this.title, this.count);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppText.serif(size: 24, weight: FontWeight.w700))),
          Text('$count', style: AppText.sans(size: 15, color: AppColors.inkSoft)),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final String title;
  final String body;
  const _Empty(this.title, this.body);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.parchment.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.lineSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.serif(size: 18)),
          const SizedBox(height: 4),
          Text(body, style: AppText.hint()),
        ],
      ),
    );
  }
}

class _ReceivedCard extends StatelessWidget {
  final BookRequest request;
  const _ReceivedCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final (tagText, tagKind) = switch (r.state) {
      RequestState.pending => ('Pending', TagKind.amber),
      RequestState.accepted => ('Accepted', TagKind.green),
      RequestState.declined => ('Declined', TagKind.red),
      RequestState.cancelled => ('Withdrawn', TagKind.neutral),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(name: r.person, size: 50, imageId: r.personRef.avatarId),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.person, style: AppText.sans(size: 19, weight: FontWeight.w600)),
                    Text('${r.personInfo} · ${r.when}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.sans(size: 13.5, color: AppColors.inkSoft)),
                  ],
                ),
              ),
              StatusTag(tagText, kind: tagKind),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(color: AppColors.parchment, borderRadius: BorderRadius.circular(16)),
            child: Text('“${r.message}”', style: AppText.serif(size: 17, weight: FontWeight.w400, height: 1.45)),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              BookCover(book: r.book, width: 42, height: 60, radius: 3),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.book.title, style: AppText.sans(size: 17, weight: FontWeight.w600)),
                    Text('${r.length} · ${r.place}', style: AppText.sans(size: 14, color: AppColors.inkSoft)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (r.state == RequestState.pending)
            Row(
              children: [
                Expanded(
                  child: OutlineBtn(
                    label: 'Decline',
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (_) => _ConfirmDialog(
                          title: 'Decline this request?',
                          body: '${r.person.split(' ').first} will be told the book is not available. '
                              'This cannot be undone.',
                          confirm: 'Decline',
                          destructive: true,
                        ),
                      );
                      if (ok == true) AppState.instance.answer(r, RequestState.declined);
                    },
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: PrimaryButton(
                    label: 'Accept',
                    icon: Icons.check_rounded,
                    onPressed: () async {
                      if (!await ensureVerified(context) || !context.mounted) return;
                      // One copy, one borrower: say who else gets declined before it happens.
                      final others = AppState.instance.received
                          .where((x) => x.id != r.id && x.book.id == r.book.id && x.state == RequestState.pending)
                          .map((x) => x.person.split(' ').first)
                          .toList();
                      if (others.isNotEmpty) {
                        final go = await showDialog<bool>(
                          context: context,
                          builder: (_) => _ConfirmDialog(
                            title: 'Lend it to ${r.person.split(' ').first}?',
                            body: '${others.join(' and ')} also asked for “${r.book.title}”. You have one copy, so '
                                '${others.length == 1 ? 'that request' : 'those requests'} will be declined.',
                            confirm: 'Accept',
                          ),
                        );
                        if (go != true) return;
                      }
                      final ok = await AppState.instance.answer(r, RequestState.accepted);
                      if (ok && context.mounted) {
                        showToast(context, '${r.person.split(' ').first} can now see your phone number. Meet at',
                            emphasis: '${r.place}.');
                      }
                    },
                  ),
                ),
              ],
            )
          else
            Text(
              switch (r.state) {
                RequestState.accepted => 'Accepted. Hand it over at ${r.place}.',
                RequestState.cancelled => '${r.person.split(' ').first} withdrew this request.',
                _ => 'Declined. ${r.person.split(' ').first} has been told.',
              },
              style: AppText.hint(),
            ),
        ],
      ),
    );
  }
}

class _LoanCard extends StatelessWidget {
  final Loan loan;
  const _LoanCard({required this.loan});

  @override
  Widget build(BuildContext context) {
    final overdue = loan.overdueDays > 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(book: loan.book, width: 48, height: 68, radius: 3),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(loan.book.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.sans(size: 18.5, weight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      loan.borrowed ? 'Borrowed from ${loan.otherPerson}' : 'Lent to ${loan.otherPerson}',
                      style: AppText.sans(size: 14, color: AppColors.inkSoft),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusTag(
                overdue ? 'OVERDUE\n${loan.overdueDays} DAYS' : 'DUE\n${loan.due}',
                kind: overdue ? TagKind.red : TagKind.amber,
                upper: true,
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: AppColors.line, thickness: 1.5, height: 1),
          ),
          Row(
            children: [
              Expanded(child: _Meta('OUT', loan.out)),
              Expanded(child: _Meta('PLACE', loan.place)),
              Expanded(child: _Meta('LENGTH', loan.length)),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: overdue ? AppColors.redBg : AppColors.greenBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Avatar(name: loan.otherPerson, size: 36, imageId: loan.personRef.avatarId),
                const SizedBox(width: 14),
                Icon(Icons.phone_outlined, size: 18, color: overdue ? AppColors.redFg : AppColors.greenFg),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                  loan.phone.isEmpty ? '${loan.otherFirst} · no phone shared' : '${loan.otherFirst} · ${loan.phone}',
                  overflow: TextOverflow.ellipsis,
                  style: AppText.sans(
                    size: 16.5,
                    weight: FontWeight.w600,
                    color: overdue ? AppColors.redFg : AppColors.greenFg,
                  ),
                ),
                ),
              ],
            ),
          ),
          if (!loan.canMarkReturned) ...[
            const SizedBox(height: 12),
            Text('${loan.otherFirst} marks it as returned when you hand it back.', style: AppText.hint()),
          ] else ...[
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Mark as returned',
              height: 54,
              color: AppColors.walnut,
              onPressed: () => _confirmReturned(context, loan),
            ),
          ],
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  final String label;
  final String value;
  const _Meta(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.overline(size: 12)),
        const SizedBox(height: 2),
        Text(value, style: AppText.sans(size: 16.5, weight: FontWeight.w600)),
      ],
    );
  }
}

class _ConfirmDialog extends StatelessWidget {
  final String title;
  final String body;
  final String confirm;
  final bool destructive;
  const _ConfirmDialog({required this.title, required this.body, required this.confirm, this.destructive = false});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.paper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(title, style: AppText.serif(size: 22, weight: FontWeight.w700)),
      content: Text(body, style: AppText.sans(size: 15.5, color: AppColors.inkSoft, height: 1.5)),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      actions: [
        Row(
          children: [
            Expanded(child: OutlineBtn(label: 'Cancel', height: 52, onPressed: () => Navigator.pop(context, false))),
            const SizedBox(width: 12),
            Expanded(
              child: PrimaryButton(
                label: confirm,
                height: 52,
                color: destructive ? AppColors.brick : AppColors.cocoa,
                onPressed: () => Navigator.pop(context, true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
