import 'package:flutter/material.dart';

import '../data.dart';
import '../theme.dart';
import '../widgets.dart';

class AddQuoteScreen extends StatefulWidget {
  const AddQuoteScreen({super.key});

  @override
  State<AddQuoteScreen> createState() => _AddQuoteScreenState();
}

enum _Reference { book, author, none }

class _AddQuoteScreenState extends State<AddQuoteScreen> {
  _Reference _ref = _Reference.book;
  final _author = TextEditingController();
  String? _authorError;
  late final _book = TextEditingController(
    text: AppState.instance.readingList.isEmpty
        ? ''
        : AppState.instance.readingList.first.title,
  );
  String? _bookError;
  bool _busy = false;
  final _quote = TextEditingController();
  final _page = TextEditingController();
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _quote.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _book.dispose();
    _author.dispose();
    _quote.dispose();
    _page.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_ref == _Reference.book && _book.text.trim().isEmpty) {
      setState(
        () => _bookError =
            'Say which book it comes from, or pick “No reference”.',
      );
      return;
    }
    if (_ref == _Reference.author && _author.text.trim().isEmpty) {
      setState(
        () =>
            _authorError = 'Say who said or wrote it, or pick “No reference”.',
      );
      return;
    }
    setState(() => _busy = true);
    final ok = await AppState.instance.addQuote(
      text: _quote.text.trim(),
      book: _ref == _Reference.book ? _book.text : null,
      author: _ref == _Reference.none ? null : _author.text,
      page: _ref == _Reference.book ? _page.text : null,
      note: _note.text.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      Navigator.of(context).pop();
      showToast(context, 'Quote saved to', emphasis: 'My shelf › Quotes.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final books = AppState.instance.readingList;
    final hasQuote = _quote.text.trim().isNotEmpty;
    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 600,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BackHeader(title: 'New quote'),
                const FieldLabel('Reference'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (r, label) in const [
                      (_Reference.book, 'From a book'),
                      (_Reference.author, 'By an author'),
                      (_Reference.none, 'No reference'),
                    ])
                      PillChip(
                        label: label,
                        selected: _ref == r,
                        onTap: () => setState(() {
                          _ref = r;
                          _bookError = null;
                          _authorError = null;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_ref == _Reference.book)
                  LabeledField(
                    label: 'Book',
                    hint: 'Title of the book',
                    controller: _book,
                    error: _bookError,
                    onChanged: (_) => setState(() => _bookError = null),
                    below: books.isEmpty
                        ? null
                        : Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final b in books.take(6))
                                  PillChip(
                                    label: b.title.length > 28
                                        ? '${b.title.substring(0, 26)}…'
                                        : b.title,
                                    selected: _book.text == b.title,
                                    onTap: () => setState(() {
                                      _book.text = b.title;
                                      _bookError = null;
                                    }),
                                  ),
                              ],
                            ),
                          ),
                  ),
                if (_ref != _Reference.none)
                  LabeledField(
                    label: 'Author',
                    optional: _ref == _Reference.book,
                    hint: 'e.g. Albert Camus',
                    controller: _author,
                    error: _authorError,
                    onChanged: (_) => setState(() => _authorError = null),
                  ),
                const FieldLabel('Quote'),
                TextField(
                  controller: _quote,
                  maxLines: 4,
                  maxLength: 300,
                  style: AppText.serif(
                    size: 18,
                    weight: FontWeight.w400,
                    style: FontStyle.italic,
                    height: 1.5,
                  ),
                  buildCounter:
                      (
                        context, {
                        required currentLength,
                        required isFocused,
                        maxLength,
                      }) => Text(
                        '$currentLength / $maxLength',
                        style: AppText.sans(
                          size: 12.5,
                          color: AppColors.inkSoft,
                        ),
                      ),
                  decoration:
                      fieldDecoration(
                        hint: 'Type or paste the sentence you want to keep',
                        italicHint: true,
                        fill: const Color(0xFFF5E4B8),
                      ).copyWith(
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: Color(0xFFE9D08E),
                            width: 1.5,
                          ),
                        ),
                      ),
                ),
                const SizedBox(height: 8),
                if (_ref == _Reference.book)
                  LabeledField(
                    label: 'Page',
                    optional: true,
                    hint: 'e.g. 112',
                    controller: _page,
                    keyboard: TextInputType.number,
                  ),
                LabeledField(
                  label: 'Personal note',
                  optional: true,
                  hint: 'Why does it matter to you?',
                  controller: _note,
                  maxLines: 2,
                ),
                const SizedBox(height: 10),
                PrimaryButton(
                  label: _busy
                      ? 'Saving…'
                      : (hasQuote
                            ? 'Save quote'
                            : 'Write the quote to save it'),
                  onPressed: hasQuote && !_busy ? _save : null,
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    'Saved quotes stay private to you.',
                    style: AppText.hint(),
                  ),
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
