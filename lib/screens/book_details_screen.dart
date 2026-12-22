import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';
import 'main_shell.dart';
import 'verify_email.dart';

void openBook(BuildContext context, Book book) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookDetailsScreen(book: book)));
}

class BookDetailsScreen extends StatelessWidget {
  final Book book;
  const BookDetailsScreen({super.key, required this.book});

  /// Horizontal padding that keeps the text column readable on wide screens.
  static double sidePad(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w > 776 ? (w - 720) / 2 : 28;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final initial = book;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            // Always show the latest copy (status changes after requests).
            final book = state.bookById(initial.id) ?? initial;
            final due = book.dueAt;
            final (statusTag, statusHint) = switch (book.status) {
              BookStatus.available => (const StatusTag('Available'), 'Can be requested now'),
              BookStatus.borrowedByYou => (
                  const StatusTag('Borrowed by you', kind: TagKind.amber),
                  due == null ? 'Borrowed' : 'Return by ${longDate(due)}'
                ),
              BookStatus.yours => (
                  const StatusTag('Your book'),
                  book.available ? 'Open for lending' : 'On your shelf only'
                ),
              BookStatus.onLoan => (
                  const StatusTag('On loan', kind: TagKind.red),
                  book.mine && due != null ? 'Lent out until ${dayMonth(due)}' : 'Currently lent out'
                ),
              BookStatus.unavailable => (const StatusTag('Not lending', kind: TagKind.neutral), 'Kept on the owner’s shelf'),
            };
            return Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(child: _Hero(book: book)),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(sidePad(context), 26, sidePad(context), 24),
                        sliver: SliverList.list(children: [
                          Text(book.title, style: AppText.display(size: 34)),
                          const SizedBox(height: 6),
                          Text(book.author, style: AppText.sans(size: 17, color: AppColors.inkSoft)),
                          const SizedBox(height: 18),
                          Row(children: [
                            statusTag,
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(statusHint, style: AppText.sans(size: 14.5, color: AppColors.inkSoft)),
                            ),
                          ]),
                          const SizedBox(height: 20),
                          _OwnerCard(book: book),
                          const SizedBox(height: 18),
                          Row(children: [
                            Expanded(child: _InfoBox(label: 'CATEGORY', value: book.category)),
                            const SizedBox(width: 12),
                            Expanded(child: _InfoBox(label: 'CONDITION', value: book.condition)),
                            const SizedBox(width: 12),
                            Expanded(child: _InfoBox(label: 'PAGES', value: book.pages == 0 ? '—' : '${book.pages}')),
                          ]),
                          const SizedBox(height: 22),
                          Text('About this book', style: AppText.serif(size: 24, weight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Text(book.description, style: AppText.sans(size: 17, color: AppColors.inkSoft, height: 1.6)),
                          const SizedBox(height: 24),
                          _ReadingPicker(book: book),
                          if (book.mine) ...[
                            const SizedBox(height: 20),
                            _OwnerControls(book: book),
                          ],
                        ]),
                      ),
                    ],
                  ),
                ),
                _BottomBar(book: book),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final Book book;
  const _Hero({required this.book});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return SizedBox(
      height: 330 + top,
      child: WoodBackground(
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: EdgeInsets.only(top: top),
                child: Transform.rotate(
                  angle: 0.035,
                  child: Hero(
                    tag: 'cover-${book.id}',
                    child: BookCover(book: book, width: 180, height: 250, radius: 6),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 20,
              top: top + 12,
              child: SquareIconButton(
                icon: Icons.chevron_left_rounded,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerCard extends StatelessWidget {
  final Book book;
  const _OwnerCard({required this.book});

  @override
  Widget build(BuildContext context) {
    final mine = book.owner == 'You';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: cardDecoration(),
      child: Row(
        children: [
          Avatar(name: book.ownerFull, size: 52, imageId: book.ownerPerson.avatarId),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('OWNED BY', style: AppText.overline(size: 12)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(mine ? 'You' : book.ownerFull, style: AppText.sans(size: 18, weight: FontWeight.w700)),
                ),
                Text(book.ownerInfo,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.sans(size: 13.5, color: AppColors.inkSoft)),
              ],
            ),
          ),
          if (!mine)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: const Color(0xFFC9AE86), width: 1.5),
              ),
              child: Text('Phone after\napproval',
                  textAlign: TextAlign.center, style: AppText.sans(size: 12, weight: FontWeight.w600, height: 1.2)),
            ),
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String label;
  final String value;
  const _InfoBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.overline(size: 11)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, maxLines: 1, style: AppText.sans(size: 18, weight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final Book book;
  const _BottomBar({required this.book});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final fav = state.isFavorite(book);
    final sent = state.hasSentRequestFor(book);

    Widget action;
    if (sent) {
      action = OutlineBtn(
        icon: Icons.schedule_rounded,
        label: 'Sent · waiting for ${book.owner}',
        onPressed: () {
          Navigator.of(context).popUntil((r) => r.isFirst);
          ShellController.go(2, requests: 1);
        },
      );
    } else if (book.status == BookStatus.available) {
      action = PrimaryButton(label: 'Request this book', onPressed: () async {
        if (await ensureVerified(context) && context.mounted) showRequestSheet(context, book);
      });
    } else if (book.status == BookStatus.borrowedByYou) {
      action = OutlineBtn(
        icon: Icons.event_outlined,
        label: book.dueAt == null ? 'Borrowed' : 'Due ${dayMonth(book.dueAt!)}',
        onPressed: () {
          Navigator.of(context).popUntil((r) => r.isFirst);
          ShellController.go(2, requests: 2);
        },
      );
    } else {
      action = book.mine
          ? const OutlineBtn(label: 'This is your book')
          : book.status == BookStatus.unavailable
              ? OutlineBtn(icon: Icons.block_rounded, label: '${book.owner} isn’t lending it now')
              : OutlineBtn(icon: Icons.schedule_rounded, label: 'On loan · ask ${book.owner} later');
    }

    return Container(
      padding: EdgeInsets.fromLTRB(
        BookDetailsScreen.sidePad(context),
        16,
        BookDetailsScreen.sidePad(context),
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 68,
            height: 68,
            child: Material(
              color: fav ? AppColors.redBg : Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppColors.line, width: 1.5),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  state.toggleFavorite(book);
                  showToast(context, fav ? 'Removed from favorites.' : 'Added to', emphasis: fav ? null : 'My shelf › Favorites.');
                },
                child: Icon(
                  fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: fav ? AppColors.brick : AppColors.ink,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(child: SizedBox(height: 68, child: action)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Request sheet — presets instead of typing.
// ---------------------------------------------------------------------------

Future<void> showRequestSheet(BuildContext context, Book book) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (_) => BottomSheetFrame(child: _RequestSheet(book: book)),
  );
  if (sent == true && context.mounted) {
    if (AppState.instance.isDemoOwner(book)) {
      // Demo students lend straight away.
      showToast(context, '${book.owner} lent it to you. Their number is in', emphasis: 'Requests › Loans.');
    } else {
      showToast(context, 'Request sent to ${book.owner}. Follow it in', emphasis: 'Requests › Sent.');
    }
  }
}

class _RequestSheet extends StatefulWidget {
  final Book book;
  const _RequestSheet({required this.book});

  @override
  State<_RequestSheet> createState() => _RequestSheetState();
}

class _RequestSheetState extends State<_RequestSheet> {
  int _length = 1;
  String _place = 'Library hall';
  bool _busy = false;
  final _message = TextEditingController();

  // (label, short end date, long end date, days) — counted from today.
  late final List<(String, String, String, int)> _lengths = [
    for (final days in const [7, 14, 21])
      () {
        final end = DateTime.now().add(Duration(days: days));
        return (weeksLabel(days), 'until ${dayMonth(end)}', longDate(end), days);
      }(),
  ];
  static const _places = ['Library hall', 'Library', 'Cafeteria', 'Amphi A', 'Amphi B'];

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.book;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.paper,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(26, 12, 26, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 68,
                    height: 5,
                    decoration: BoxDecoration(color: const Color(0xFFCDB592), borderRadius: BorderRadius.circular(4)),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    BookCover(book: b, width: 50, height: 74, radius: 3),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Borrow this book', style: AppText.serif(size: 27, weight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text('${b.title} · from ${b.ownerFull}',
                              style: AppText.sans(size: 14.5, color: AppColors.inkSoft)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const FieldLabel('How long do you need it?'),
                Row(
                  children: [
                    for (var i = 0; i < _lengths.length; i++) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _length = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            height: 70,
                            decoration: BoxDecoration(
                              color: _length == i ? AppColors.cocoa : AppColors.field,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _length == i ? AppColors.cocoa : AppColors.line, width: 1.5),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(_lengths[i].$1,
                                    style: AppText.sans(
                                        size: 18,
                                        weight: FontWeight.w700,
                                        color: _length == i ? Colors.white : AppColors.ink)),
                                const SizedBox(height: 2),
                                Text(_lengths[i].$2,
                                    style: AppText.sans(
                                        size: 13,
                                        color: _length == i ? const Color(0xFFEADBC4) : AppColors.inkSoft)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 18),
                const FieldLabel('Where to meet?'),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final p in _places)
                      PillChip(label: p, selected: _place == p, onTap: () => setState(() => _place = p)),
                  ],
                ),
                const SizedBox(height: 18),
                FieldLabel('Message to ${b.owner}', optional: true),
                TextField(
                  controller: _message,
                  maxLines: 2,
                  style: AppText.sans(size: 17),
                  decoration: fieldDecoration(hint: 'Hi ${b.owner}, I need it for...'),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: AppColors.amberBg, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 20, color: AppColors.walnut),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            style: AppText.sans(size: 14.5, color: AppColors.walnut, height: 1.45),
                            children: [
                              const TextSpan(text: 'Return by '),
                              TextSpan(text: _lengths[_length].$3, style: const TextStyle(fontWeight: FontWeight.w700)),
                              TextSpan(text: '. ${b.owner}\'s phone number appears once the request is accepted.'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(child: OutlineBtn(label: 'Cancel', height: 66, onPressed: () => Navigator.pop(context))),
                    const SizedBox(width: 14),
                    Expanded(
                      child: PrimaryButton(
                        label: _busy ? 'Sending…' : 'Send request',
                        height: 66,
                        onPressed: _busy
                            ? null
                            : () async {
                                setState(() => _busy = true);
                                final ok = await AppState.instance.sendRequest(
                                  b,
                                  lengthDays: _lengths[_length].$4,
                                  place: _place,
                                  message: _message.text.trim(),
                                );
                                if (!context.mounted) return;
                                setState(() => _busy = false);
                                if (ok) Navigator.pop(context, true);
                              },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Want to read / Reading / Finished" for any book on campus.
class _ReadingPicker extends StatelessWidget {
  final Book book;
  const _ReadingPicker({required this.book});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final current = state.reading[book.id];
    const labels = {
      ReadingStatus.wantToRead: 'Want to read',
      ReadingStatus.reading: 'Reading',
      ReadingStatus.finished: 'Finished',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('On my reading list', style: AppText.serif(size: 20, weight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final e in labels.entries)
              PillChip(
                label: e.value,
                selected: current == e.key,
                showCheck: true,
                onTap: () => state.setReading(book, current == e.key ? null : e.key),
              ),
          ],
        ),
      ],
    );
  }
}

/// Lending switch and removal, shown on my own books.
class _OwnerControls extends StatelessWidget {
  final Book book;
  const _OwnerControls({required this.book});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final onLoan = book.status == BookStatus.onLoan;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 10, 10),
      decoration: cardDecoration(radius: 20),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Available for lending', style: AppText.sans(size: 17, weight: FontWeight.w600)),
                    Text(
                      onLoan ? 'It is out right now.' : 'Turn off to keep it on your shelf only.',
                      style: AppText.hint(),
                    ),
                  ],
                ),
              ),
              Switch(
                value: book.available,
                onChanged: (v) async {
                  if (v && !await ensureVerified(context)) return;
                  await state.setLending(book, v);
                },
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.greenStrong,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: AppColors.lineSoft,
                trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
              ),
            ],
          ),
          const Divider(color: AppColors.line),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onLoan
                  ? null
                  : () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: AppColors.paper,
                          title: Text('Remove this book?', style: AppText.serif(size: 22, weight: FontWeight.w700)),
                          content: Text('“${book.title}” leaves the campus shelf. Pending requests are declined.',
                              style: AppText.sans(size: 15.5, color: AppColors.inkSoft, height: 1.5)),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: Text('Remove', style: AppText.sans(weight: FontWeight.w700, color: AppColors.brick)),
                            ),
                          ],
                        ),
                      );
                      if (ok != true || !context.mounted) return;
                      if (await state.removeBook(book) && context.mounted) {
                        Navigator.of(context).pop();
                        showToast(context, '“${book.title}” was removed from the shelf.');
                      }
                    },
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.brick),
              label: Text('Remove from campus shelf',
                  style: AppText.sans(size: 15, weight: FontWeight.w600, color: onLoan ? AppColors.inkFaint : AppColors.brick)),
            ),
          ),
        ],
      ),
    );
  }
}
