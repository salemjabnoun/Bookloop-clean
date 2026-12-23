import 'package:flutter/material.dart';

import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'add_quote_screen.dart';
import 'book_details_screen.dart';
import 'main_shell.dart';
import 'signup_screen.dart';

class ShelfScreen extends StatelessWidget {
  const ShelfScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([state, ShellController.shelfTab]),
      builder: (context, _) {
        final tab = ShellController.shelfTab.value;
        return Stack(
          children: [
            SafeArea(
              bottom: false,
              child: ListView(
                padding: EdgeInsets.fromLTRB(pagePadding(context), 16, pagePadding(context), bottomClearance(context)),
                children: [
                  Text('My shelf', style: AppText.display(size: 40)),
                  const SizedBox(height: 22),
                  SegmentedTabs(
                    labels: const ['Reading list', 'Quotes', 'Favorites'],
                    index: tab,
                    onChanged: (i) => ShellController.shelfTab.value = i,
                  ),
                  const SizedBox(height: 20),
                  // Not const: Flutter skips const widgets, so they would miss new data.
                  switch (tab) {
                    0 => _ReadingList(),
                    1 => _Quotes(),
                    _ => _Favorites(),
                  },
                ],
              ),
            ),
            if (tab == 1)
              Positioned(
                right: 26,
                bottom: bottomClearance(context) - 6,
                child: FloatingActionButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddQuoteScreen())),
                  backgroundColor: AppColors.cocoa,
                  foregroundColor: Colors.white,
                  shape: const CircleBorder(),
                  child: const Icon(Icons.add_rounded, size: 34),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Reading list
// ---------------------------------------------------------------------------

class _ReadingList extends StatefulWidget {
  const _ReadingList();

  @override
  State<_ReadingList> createState() => _ReadingListState();
}

class _ReadingListState extends State<_ReadingList> {
  ReadingStatus _filter = ReadingStatus.reading;

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final all = state.readingList;
    final shown = state.readingWith(_filter);
    final labels = {
      ReadingStatus.reading: 'Reading',
      ReadingStatus.wantToRead: 'Want to read',
      ReadingStatus.finished: 'Finished',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The shelf illustration.
        Container(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 14),
          decoration: BoxDecoration(
            color: AppColors.parchment,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.line, width: 1.5),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 172,
                child: all.isEmpty
                    ? Center(
                        child: Text(
                          'Your shelf is empty. Open any book and mark it “Want to read”, “Reading” or “Finished”.',
                          textAlign: TextAlign.center,
                          style: AppText.sans(size: 15, color: AppColors.inkSoft, height: 1.5),
                        ),
                      )
                    : ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: all.length,
                        itemBuilder: (_, i) => Align(
                          alignment: Alignment.bottomCenter,
                          child: _Spine(book: all[i], height: const <double>[172, 160, 160, 172, 160, 172][i % 6]),
                        ),
                      ),
              ),
              Container(
                height: 9,
                decoration: BoxDecoration(
                  color: AppColors.cocoa,
                  borderRadius: BorderRadius.circular(3),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 4, offset: const Offset(0, 3))],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: Text('${all.length} BOOKS ON YOUR LIST', style: AppText.overline(size: 12.5))),
                  Text('${state.readingWith(ReadingStatus.finished).length} FINISHED',
                      style: AppText.overline(size: 12.5, color: AppColors.cocoa)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (final s in ReadingStatus.values) ...[
                PillChip(
                  label: '${labels[s]} · ${state.readingWith(s).length}',
                  selected: _filter == s,
                  onTap: () => setState(() => _filter = s),
                ),
                const SizedBox(width: 10),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (final b in shown)
          BookRow(
            book: b,
            subtitle: switch (b.status) {
              BookStatus.borrowedByYou => '${b.author} · borrowed from ${b.owner}',
              BookStatus.yours || BookStatus.onLoan => '${b.author} · your copy',
              _ => '${b.author} · ${b.owner}',
            },
            tag: switch (_filter) {
              ReadingStatus.reading => const StatusTag('Reading now', kind: TagKind.amber),
              ReadingStatus.wantToRead => const StatusTag('Want to read'),
              ReadingStatus.finished => const StatusTag('Finished', kind: TagKind.neutral),
            },
            onTap: () => openBook(context, b),
          ),
      ],
    );
  }
}

class _Spine extends StatelessWidget {
  final Book book;
  final double height;
  const _Spine({required this.book, required this.height});

  @override
  Widget build(BuildContext context) {
    final dark = book.spine.computeLuminance() < 0.45;
    final short = book.id == 'worry' ? 'Dale Carnegie' : (book.id == 'dormir' ? 'Bien dormir' : book.title);
    return Container(
      width: 34,
      height: height,
      margin: const EdgeInsets.only(right: 4),
      decoration: BoxDecoration(
        color: book.spine,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 3, offset: const Offset(1, 0))],
      ),
      child: RotatedBox(
        quarterTurns: 3,
        child: Center(
          child: Text(
            short,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.serif(size: 13, weight: FontWeight.w700, color: dark ? Colors.white : AppColors.ink),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Quotes
// ---------------------------------------------------------------------------

class _Quotes extends StatefulWidget {
  const _Quotes();

  @override
  State<_Quotes> createState() => _QuotesState();
}

class _QuotesState extends State<_Quotes> {
  String _query = '';
  bool _withNotes = false;

  static const _tints = [
    (Color(0xFFF5E4B8), Color(0xFFE9D08E)),
    (Color(0xFFF6DACF), Color(0xFFEDC3B3)),
    (Color(0xFFEEDFC6), Color(0xFFCDB592)),
  ];

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final q = _query.toLowerCase();
    final withNotes = state.quotes.where((x) => x.note != null).length;
    final shown = state.quotes.where((x) {
      if (_withNotes && x.note == null) return false;
      return q.isEmpty || x.text.toLowerCase().contains(q) || x.sourceLine.toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SearchBox(hint: 'Search your quotes', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: 16),
        Row(
          children: [
            PillChip(label: 'All · ${state.quotes.length}', selected: !_withNotes, onTap: () => setState(() => _withNotes = false)),
            const SizedBox(width: 10),
            PillChip(label: 'With notes · $withNotes', selected: _withNotes, onTap: () => setState(() => _withNotes = true)),
          ],
        ),
        const SizedBox(height: 18),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Text('No quote matches. Tap + to keep a new line.', textAlign: TextAlign.center, style: AppText.hint()),
          ),
        for (final quote in shown)
          Builder(builder: (context) {
            final i = state.quotes.indexOf(quote);
            final (bg, border) = _tints[i % _tints.length];
            return Container(
              margin: const EdgeInsets.only(bottom: 18),
              padding: const EdgeInsets.fromLTRB(22, 20, 16, 14),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: border, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('“${quote.text}”', style: AppText.serif(size: 19.5, weight: FontWeight.w400, height: 1.5)),
                  if (quote.note != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.only(left: 14),
                      decoration: const BoxDecoration(
                        border: Border(left: BorderSide(color: Color(0xFFCDB592), width: 3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('MY NOTE', style: AppText.overline(size: 11.5)),
                          const SizedBox(height: 2),
                          Text(quote.note!, style: AppText.sans(size: 14.5, color: AppColors.inkSoft)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          quote.sourceLine.isEmpty ? 'No reference' : quote.sourceLine,
                          style: AppText.sans(size: 14, color: AppColors.inkSoft),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete quote',
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.ink, size: 22),
                        onPressed: () {
                          state.removeQuote(quote);
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(SnackBar(
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: AppColors.walnut,
                              margin: const EdgeInsets.fromLTRB(24, 0, 24, 110),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                              content: Text('Quote deleted.', style: AppText.sans(size: 15, color: const Color(0xFFF3E7D3))),
                              action: SnackBarAction(
                                label: 'Undo',
                                textColor: const Color(0xFFE9B868),
                                onPressed: () => state.restoreQuote(i, quote),
                              ),
                            ));
                        },
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Favorites
// ---------------------------------------------------------------------------

class _Favorites extends StatelessWidget {
  const _Favorites();

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final favs = state.favorites;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (favs.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text('Tap the heart on any book to keep it here.', style: AppText.hint()),
          )
        else
          LayoutBuilder(builder: (context, c) {
            final cols = (c.maxWidth / 170).floor().clamp(3, 6);
            final w = (c.maxWidth - (cols - 1) * 18) / cols;
            return Wrap(
              spacing: 18,
              runSpacing: 22,
              children: [
                for (final b in favs)
                  GestureDetector(
                    onTap: () => openBook(context, b),
                    child: SizedBox(
                      width: w,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          BookCover(book: b, width: w, height: w * 1.45, radius: 4),
                          const SizedBox(height: 10),
                          Text(b.title, style: AppText.sans(size: 16, weight: FontWeight.w700, height: 1.25)),
                          Text(b.author, style: AppText.sans(size: 14, color: AppColors.inkSoft)),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          }),
        SectionTitle(
          'Favorite genres',
          trailing: GestureDetector(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GenresScreen())),
            child: Text('Edit', style: AppText.sans(size: 16, weight: FontWeight.w700, color: AppColors.cocoa)),
          ),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [for (final g in state.genres) PillChip(label: g, selected: true)],
        ),
        const SizedBox(height: 26),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.parchment,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.line, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('BECAUSE YOU LIKE THESE', style: AppText.overline(color: AppColors.cocoa, size: 13)),
              const SizedBox(height: 8),
              Text(
                switch (state.newInMyGenres) {
                  0 => 'No new book in your genres this week yet. Picks for you updates as soon as one lands.',
                  1 => 'One new book in your genres landed on campus this week. It is already in Picks for you.',
                  final n => '$n new books in your genres landed on campus this week. They are already in Picks for you.',
                },
                style: AppText.sans(size: 16.5, color: AppColors.inkSoft, height: 1.55),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
