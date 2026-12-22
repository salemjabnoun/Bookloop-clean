import 'dart:ui' show PathMetric;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_error.dart';
import '../images.dart';

import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'verify_email.dart';

/// Opens "Add a book"; asks to confirm the email first when needed.
Future<void> openAddBook(BuildContext context) async {
  // Kept before waiting: Home rebuilds its cards once the email is confirmed.
  final navigator = Navigator.of(context);
  if (!await ensureVerified(context)) return;
  await navigator.push(MaterialPageRoute(builder: (_) => const AddBookScreen()));
}

class AddBookScreen extends StatefulWidget {
  const AddBookScreen({super.key});

  @override
  State<AddBookScreen> createState() => _AddBookScreenState();
}

class _AddBookScreenState extends State<AddBookScreen> {
  final _title = TextEditingController();
  final _author = TextEditingController();
  final _description = TextEditingController();
  String _category = 'Novels';
  String _condition = 'Good';
  bool _available = true;
  bool _submitted = false;
  bool _busy = false;
  Uint8List? _cover;
  String? _coverType;

  static const _categories = AppState.allGenres;
  static const _conditions = ['Like new', 'Good', 'Worn'];

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _description.dispose();
    super.dispose();
  }

  String? get _titleError => _submitted && _title.text.trim().isEmpty ? 'Add the title so borrowers can find it.' : null;
  String? get _authorError => _submitted && _author.text.trim().isEmpty ? 'Add the author, as written on the cover.' : null;

  Future<void> _pickCover() async {
    final picked = await pickImage(context);
    if (picked != null) {
      setState(() {
        _cover = picked.$1;
        _coverType = picked.$2;
      });
    }
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (_titleError != null || _authorError != null) return;
    setState(() => _busy = true);
    try {
      await AppState.instance.lendBook(
        title: _title.text.trim(),
        author: _author.text.trim(),
        category: _category,
        condition: _condition,
        description: _description.text.trim(),
        available: _available,
        coverBytes: _cover,
        coverType: _coverType,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      showToast(context, '“${_title.text.trim()}” is on the shelf.', emphasis: _available ? 'Open for lending.' : null);
    } on AppException catch (e) {
      if (mounted) showToast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 600,
          child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BackHeader(title: 'Add a book'),
              if (_cover != null)
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(_cover!, width: 96, height: 142, fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Cover photo added', style: AppText.sans(size: 17, weight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Wrap(spacing: 4, children: [
                            TextButton(onPressed: _pickCover, child: const Text('Change')),
                            TextButton(
                              onPressed: () => setState(() => _cover = null),
                              child: Text('Remove', style: AppText.sans(weight: FontWeight.w600, color: AppColors.brick)),
                            ),
                          ]),
                        ],
                      ),
                    ),
                  ],
                )
              else
              GestureDetector(
                onTap: _pickCover,
                child: CustomPaint(
                  foregroundPainter: _DashedBorder(),
                  child: Container(
                    width: double.infinity,
                    height: 142,
                    decoration: BoxDecoration(color: AppColors.parchment, borderRadius: BorderRadius.circular(20)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.photo_camera_outlined, size: 28, color: AppColors.ink),
                        const SizedBox(height: 10),
                        Text('Add a cover photo', style: AppText.sans(size: 18, weight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text('Optional · helps borrowers recognize it', style: AppText.hint()),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              LabeledField(
                label: 'Title',
                hint: 'e.g. Les vertueux',
                controller: _title,
                error: _titleError,
                onChanged: (_) => setState(() {}),
              ),
              LabeledField(
                label: 'Author',
                hint: 'e.g. Yasmina Khadra',
                controller: _author,
                error: _authorError,
                onChanged: (_) => setState(() {}),
              ),
              const FieldLabel('Category'),
              Wrap(spacing: 10, runSpacing: 10, children: [
                for (final c in _categories)
                  PillChip(label: c, selected: _category == c, onTap: () => setState(() => _category = c)),
              ]),
              const SizedBox(height: 18),
              const FieldLabel('Condition'),
              Wrap(spacing: 10, runSpacing: 10, children: [
                for (final c in _conditions)
                  PillChip(label: c, selected: _condition == c, onTap: () => setState(() => _condition = c)),
              ]),
              const SizedBox(height: 18),
              const FieldLabel('Description', optional: true),
              TextField(
                controller: _description,
                maxLines: 2,
                style: AppText.sans(size: 17),
                decoration: fieldDecoration(hint: 'Edition, notes inside, missing pages...'),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 14, 14),
                decoration: cardDecoration(radius: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Available for lending', style: AppText.sans(size: 17, weight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text('Turn off to keep it on your shelf only.', style: AppText.hint()),
                        ],
                      ),
                    ),
                    Switch(
                      value: _available,
                      onChanged: (v) => setState(() => _available = v),
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.greenStrong,
                      inactiveThumbColor: Colors.white,
                      inactiveTrackColor: AppColors.lineSoft,
                      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              PrimaryButton(label: _busy ? 'Saving…' : 'Put it on the shelf', onPressed: _busy ? null : _save),
              const SizedBox(height: 28),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC2A780)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20)));
    for (final PathMetric m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Lets the student take a photo or pick one from the gallery. Returns the
/// bytes and MIME type, or null when cancelled. Photos are shrunk to
/// [maxSide] pixels so they fit in a Firestore document.
Future<(Uint8List, String)?> pickImage(BuildContext context, {double maxSide = 800}) async {
  ImageSource? source = ImageSource.gallery;
  final canUseCamera = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
  if (canUseCamera) {
    source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
  if (source == null) return null;
  try {
    final file = await ImagePicker().pickImage(source: source, maxWidth: maxSide, maxHeight: maxSide, imageQuality: 75);
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.length > ImageStore.maxBytes) {
      if (context.mounted) showToast(context, 'This photo is too large. Pick a smaller one, or crop it.');
      return null;
    }
    final name = file.name.toLowerCase();
    final type = file.mimeType ??
        (name.endsWith('.png')
            ? 'image/png'
            : name.endsWith('.webp')
                ? 'image/webp'
                : name.endsWith('.gif')
                    ? 'image/gif'
                    : 'image/jpeg');
    return (bytes, type);
  } catch (_) {
    if (context.mounted) showToast(context, 'Couldn’t open your photos. Check the app’s permissions.');
    return null;
  }
}
