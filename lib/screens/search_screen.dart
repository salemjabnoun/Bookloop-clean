import 'package:flutter/material.dart';

import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'book_details_screen.dart';
import 'main_shell.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';
  String _category = 'All';
  bool _availableOnly = false;

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        // Only categories that have a book, so no chip leads to an empty list.
        final used = {for (final b in state.campusBooks) b.category};
        final categories = ['All', ...AppState.allGenres.where(used.contains)];
        if (!categories.contains(_category)) _category = 'All';
        final q = _query.toLowerCase().trim();
        final results = state.campusBooks.where((b) {
          if (_category != 'All' && b.category != _category) return false;
          if (_availableOnly && b.status != BookStatus.available) return false;
          if (q.isEmpty) return true;
          return b.title.toLowerCase().contains(q) ||
              b.author.toLowerCase().contains(q) ||
              b.category.toLowerCase().contains(q);
        }).toList();

        return SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(28, 16, 28, 0),
                sliver: SliverList.list(children: [
                  Text('Find a book', style: AppText.display(size: 40)),
                  const SizedBox(height: 22),
                  SearchBox(hint: 'Title, author or topic', onChanged: (v) => setState(() => _query = v)),
                  const SizedBox(height: 18),
                ]),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 44,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, i) => PillChip(
                      label: categories[i],
                      selected: _category == categories[i],
                      onTap: () => setState(() => _category = categories[i]),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(28, 18, 28, 8),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${results.length} BOOK${results.length == 1 ? '' : 'S'} ON CAMPUS',
                          style: AppText.overline(size: 14),
                        ),
                      ),
                      Text('Available only', style: AppText.sans(size: 15, color: AppColors.inkSoft)),
                      const SizedBox(width: 6),
                      Transform.scale(
                        scale: 0.85,
                        child: Switch(
                          value: _availableOnly,
                          onChanged: (v) => setState(() => _availableOnly = v),
                          activeThumbColor: Colors.white,
                          activeTrackColor: AppColors.greenStrong,
                          inactiveThumbColor: Colors.white,
                          inactiveTrackColor: AppColors.lineSoft,
                          trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (results.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.all(40),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      children: [
                        const Icon(Icons.menu_book_outlined, size: 48, color: AppColors.inkFaint),
                        const SizedBox(height: 12),
                        Text('No book matches yet.', style: AppText.serif(size: 20)),
                        const SizedBox(height: 6),
                        Text('Try another word, or turn off “Available only”.',
                            textAlign: TextAlign.center, style: AppText.hint()),
                      ],
                    ),
                  ),
                ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(28, 4, 28, bottomClearance(context)),
                sliver: SliverList.builder(
                  itemCount: results.length,
                  itemBuilder: (context, i) {
                    final b = results[i];
                    return BookRow(
                      book: b,
                      subtitle: '${b.author} · ${b.owner}',
                      tag: tagForBook(b),
                      onTap: () => openBook(context, b),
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
