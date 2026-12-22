import 'package:flutter/material.dart';

import 'data.dart';
import 'images.dart';
import 'logo.dart';
import 'theme.dart';

// ---------------------------------------------------------------------------
// Brand
// ---------------------------------------------------------------------------

class BrandMark extends StatelessWidget {
  final Color color;
  final double size;
  const BrandMark({super.key, this.color = AppColors.ink, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        LogoMark(size: size * 1.55, light: color.computeLuminance() > 0.5),
        SizedBox(width: size * 0.45),
        Text('BookLoop', style: AppText.serif(size: size, weight: FontWeight.w700, color: color)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Book cover — drawn, not photographed.
// ---------------------------------------------------------------------------

class BookCover extends StatelessWidget {
  final Book book;
  final double width;
  final double? height;
  final double radius;
  final bool shadow;

  const BookCover({
    super.key,
    required this.book,
    this.width = 48,
    this.height,
    this.radius = 4,
    this.shadow = true,
  });

  @override
  Widget build(BuildContext context) {
    final h = height ?? width * 1.5;
    final c = book.cover;
    final asset = book.coverAsset;
    final photo = book.coverId;
    if (asset != null || photo != null) {
      return Container(
        width: width,
        height: h,
        decoration: BoxDecoration(
          color: c.bg,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: shadow
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 10 * (width / 120) + 2,
                    offset: Offset(0, 4 * (width / 120) + 1),
                  ),
                ]
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: photo != null
            ? StoredImage(photo, semanticLabel: '${book.title} cover')
            : Image.asset(
                asset!,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                semanticLabel: '${book.title} cover',
              ),
      );
    }
    final scale = width / 120; // designs are tuned for a 120px-wide cover
    final titleStyle = c.serifTitle
        ? AppText.serif(size: 17 * scale, weight: FontWeight.w700, color: c.fg, height: 1.05)
        : AppText.sans(size: 16 * scale, weight: FontWeight.w800, color: c.fg, height: 1.05);
    final authorStyle = AppText.sans(
      size: 8.5 * scale,
      weight: FontWeight.w700,
      color: c.band ? c.bg : c.fg.withValues(alpha: 0.8),
      letterSpacing: 0.6 * scale,
    );

    return Container(
      width: width,
      height: h,
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 10 * scale + 2,
                  offset: Offset(0, 4 * scale + 1),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Spine shading on the left edge.
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 6 * scale + 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  Colors.black.withValues(alpha: 0.18),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
          if (c.circle)
            Positioned(
              left: width * 0.18,
              right: width * 0.18,
              top: h * 0.42,
              child: AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                ),
              ),
            ),
          if (!c.circle)
            Positioned(
              left: width * 0.14,
              right: width * 0.14,
              bottom: h * 0.2,
              height: 3 * scale + 1,
              child: ColoredBox(color: c.accent),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(10 * scale + 2, 0, 8 * scale + 2, 8 * scale),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (c.band)
                  Container(
                    width: double.infinity,
                    margin: EdgeInsets.only(top: 8 * scale),
                    padding: EdgeInsets.symmetric(vertical: 4 * scale),
                    color: c.accent,
                    child: Text(
                      book.author.toUpperCase(),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: authorStyle,
                    ),
                  ),
                SizedBox(height: 12 * scale),
                Text(
                  book.title,
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.clip,
                  style: titleStyle,
                ),
                const Spacer(),
                if (!c.band)
                  Text(
                    book.author,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: authorStyle,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Avatars — initials on a warm tint.
// ---------------------------------------------------------------------------

class Avatar extends StatelessWidget {
  final String name;
  final double size;
  final Color? ring;
  final String? imageId; // photo in Firestore `images/`
  const Avatar({super.key, required this.name, this.size = 40, this.ring, this.imageId});

  static const _tints = [
    Color(0xFFD9B99B),
    Color(0xFFB7C4A3),
    Color(0xFFC9A27E),
    Color(0xFFA9B8C9),
    Color(0xFFE0B48A),
    Color(0xFFBFA6C9),
  ];

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+'));
    final initials = parts.take(2).map((p) => p.isEmpty ? '' : p[0]).join().toUpperCase();
    final tint = _tints[name.codeUnits.fold<int>(0, (a, b) => a + b) % _tints.length];
    return Container(
      width: size,
      height: size,
      padding: ring != null ? const EdgeInsets.all(2.5) : EdgeInsets.zero,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ring,
        border: Border.all(color: Colors.white, width: ring != null ? 0 : 1.5),
      ),
      child: Container(
        decoration: BoxDecoration(shape: BoxShape.circle, color: tint),
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: Text(
                initials,
                style: AppText.sans(size: size * 0.36, weight: FontWeight.w700, color: AppColors.walnut),
              ),
            ),
            if (imageId case final id?) StoredImage(id, semanticLabel: '$name\'s profile picture'),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Status tags — colour always travels with a word.
// ---------------------------------------------------------------------------

enum TagKind { green, amber, red, neutral }

class StatusTag extends StatelessWidget {
  final String text;
  final TagKind kind;
  final bool upper;
  const StatusTag(this.text, {super.key, this.kind = TagKind.green, this.upper = false});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (kind) {
      TagKind.green => (AppColors.greenBg, AppColors.greenFg),
      TagKind.amber => (AppColors.amberBg, AppColors.amberFg),
      TagKind.red => (AppColors.redBg, AppColors.redFg),
      TagKind.neutral => (AppColors.parchment, AppColors.inkSoft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: upper
            ? AppText.sans(size: 12, weight: FontWeight.w800, color: fg, letterSpacing: 0.8, height: 1.1)
            : AppText.sans(size: 13.5, weight: FontWeight.w700, color: fg),
      ),
    );
  }
}

StatusTag tagForBook(Book b) => switch (b.status) {
      BookStatus.available => const StatusTag('Available'),
      BookStatus.borrowedByYou => const StatusTag('Borrowed by you', kind: TagKind.amber),
      BookStatus.yours => const StatusTag('Your book'),
      BookStatus.onLoan => const StatusTag('On loan', kind: TagKind.red),
      BookStatus.unavailable => const StatusTag('Not lending', kind: TagKind.neutral),
    };

// ---------------------------------------------------------------------------
// Buttons
// ---------------------------------------------------------------------------

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final Color textColor;
  final double height;

  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.color = AppColors.cocoa,
    this.textColor = Colors.white,
    this.height = 58,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: height,
      decoration: BoxDecoration(
        color: enabled ? color : AppColors.disabled,
        borderRadius: BorderRadius.circular(18),
        boxShadow: enabled
            ? [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6))]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onPressed,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: enabled ? textColor : AppColors.inkFaint, size: 22),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.sans(
                      size: 18,
                      weight: FontWeight.w600,
                      color: enabled ? textColor : AppColors.inkFaint.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class OutlineBtn extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;
  final double? width;
  final Color fg;

  const OutlineBtn({
    super.key,
    this.label,
    this.icon,
    this.onPressed,
    this.height = 58,
    this.width,
    this.fg = AppColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: width,
      child: Material(
        color: AppColors.field,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.line, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onPressed,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) Icon(icon, color: fg, size: 22),
                if (icon != null && label != null) const SizedBox(width: 8),
                if (label != null)
                  Flexible(
                    child: Text(
                      label!,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.sans(size: 18, weight: FontWeight.w600, color: fg),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Square rounded back button used on secondary pages.
class SquareIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  const SquareIconButton({super.key, required this.icon, this.onTap, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Icon(icon, size: 22, color: AppColors.ink),
        ),
      ),
    );
  }
}

class BackHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const BackHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Row(
        children: [
          SquareIconButton(
            icon: Icons.chevron_left_rounded,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(title, style: AppText.serif(size: 23, weight: FontWeight.w700))),
          ?trailing,
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Inputs
// ---------------------------------------------------------------------------

InputDecoration fieldDecoration({
  String? hint,
  bool error = false,
  Widget? suffix,
  bool italicHint = false,
  Color? fill,
}) {
  OutlineInputBorder border(Color c, [double w = 1.5]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: italicHint
        ? AppText.serif(size: 17, weight: FontWeight.w400, style: FontStyle.italic, color: AppColors.inkSoft, height: 1.5)
        : AppText.sans(size: 17, color: AppColors.inkSoft),
    filled: true,
    fillColor: fill ?? (error ? AppColors.errorFill : AppColors.field),
    hoverColor: Colors.transparent,
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    enabledBorder: border(error ? AppColors.brick : AppColors.line),
    focusedBorder: border(error ? AppColors.brick : AppColors.cocoa, 2),
    border: border(AppColors.line),
    suffixIcon: suffix,
  );
}

class FieldLabel extends StatelessWidget {
  final String text;
  final bool optional;
  const FieldLabel(this.text, {super.key, this.optional = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(text: text, style: AppText.label()),
          if (optional) TextSpan(text: ' (optional)', style: AppText.sans(size: 14, color: AppColors.ink)),
        ]),
      ),
    );
  }
}

class LabeledField extends StatelessWidget {
  final String label;
  final bool optional;
  final String? hint;
  final String? helper;
  final String? error;
  final TextEditingController? controller;
  final bool obscure;
  final int maxLines;
  final Widget? suffix;
  final TextInputType? keyboard;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final Iterable<String>? autofillHints;
  final Widget? below; // e.g. "Did you mean ...?" under the field

  const LabeledField({
    super.key,
    required this.label,
    this.optional = false,
    this.hint,
    this.helper,
    this.error,
    this.controller,
    this.obscure = false,
    this.maxLines = 1,
    this.suffix,
    this.keyboard,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.autofillHints,
    this.below,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(label, optional: optional),
          TextField(
            controller: controller,
            focusNode: focusNode,
            autofillHints: autofillHints,
            obscureText: obscure,
            obscuringCharacter: '•',
            maxLines: obscure ? 1 : maxLines,
            keyboardType: keyboard,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            style: AppText.sans(size: 17, color: AppColors.ink, letterSpacing: obscure ? 3 : null),
            decoration: fieldDecoration(hint: hint, error: error != null, suffix: suffix),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(Icons.error_outline_rounded, size: 15, color: AppColors.brick),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(error!, style: AppText.sans(size: 14, color: AppColors.brick, height: 1.4)),
                  ),
                ],
              ),
            )
          else if (helper != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(helper!, style: AppText.hint()),
            ),
          ?below,
        ],
      ),
    );
  }
}

class SearchBox extends StatelessWidget {
  final String hint;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  const SearchBox({super.key, required this.hint, this.onTap, this.onChanged, this.readOnly = false});

  @override
  Widget build(BuildContext context) {
    return TextField(
      readOnly: readOnly,
      onTap: onTap,
      onChanged: onChanged,
      style: AppText.sans(size: 17),
      decoration: fieldDecoration(hint: hint).copyWith(
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: 18, right: 8),
          child: Icon(Icons.search_rounded, color: AppColors.ink, size: 24),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Chips and tabs
// ---------------------------------------------------------------------------

class PillChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool showCheck;
  final VoidCallback? onTap;
  const PillChip({super.key, required this.label, this.selected = false, this.showCheck = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.cocoa : AppColors.field,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: selected ? AppColors.cocoa : AppColors.line, width: 1.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected && showCheck) ...[
              const Icon(Icons.check_rounded, size: 16, color: Colors.white),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppText.sans(
                size: 16,
                weight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.walnut,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SegmentedTabs extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final Map<int, int> badges;
  const SegmentedTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.badges = const {},
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.parchment,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 46,
                  decoration: BoxDecoration(
                    color: i == index ? AppColors.field : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: i == index
                        ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, 2))]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        labels[i],
                        style: AppText.sans(
                          size: 16,
                          weight: i == index ? FontWeight.w600 : FontWeight.w500,
                          color: i == index ? AppColors.ink : AppColors.inkSoft,
                        ),
                      ),
                      if ((badges[i] ?? 0) > 0) ...[
                        const SizedBox(width: 6),
                        CountBadge(badges[i]!),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CountBadge extends StatelessWidget {
  final int count;
  final double size;
  const CountBadge(this.count, {super.key, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: AppColors.brick, shape: BoxShape.circle),
      child: Text('$count', style: AppText.sans(size: size * 0.55, weight: FontWeight.w700, color: Colors.white)),
    );
  }
}

// ---------------------------------------------------------------------------
// Cards
// ---------------------------------------------------------------------------

BoxDecoration cardDecoration({Color color = AppColors.field, double radius = 22, Color border = AppColors.line}) =>
    BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border, width: 1.5),
      boxShadow: [
        BoxShadow(color: AppColors.walnut.withValues(alpha: 0.07), blurRadius: 12, offset: const Offset(0, 4)),
      ],
    );

/// List row used in Search, Profile and the reading list.
class BookRow extends StatelessWidget {
  final Book book;
  final String subtitle;
  final Widget tag;
  final VoidCallback? onTap;
  const BookRow({super.key, required this.book, required this.subtitle, required this.tag, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Ink(
            decoration: cardDecoration(),
            padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
            child: Row(
              children: [
                BookCover(book: book, width: 50, height: 74, radius: 3),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(book.title, style: AppText.sans(size: 18.5, weight: FontWeight.w600, height: 1.25)),
                      const SizedBox(height: 4),
                      Text(subtitle, style: AppText.sans(size: 14.5, color: AppColors.inkSoft)),
                      const SizedBox(height: 12),
                      tag,
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded, color: AppColors.ink, size: 26),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(title, maxLines: 1, softWrap: false, style: AppText.serif(size: 24, weight: FontWeight.w700)),
          const SizedBox(width: 12),
          if (trailing != null)
            Expanded(
              child: Align(
                alignment: Alignment.bottomRight,
                child: DefaultTextStyle.merge(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  child: trailing!,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Wood-grain backdrop used behind book covers.
class WoodBackground extends StatelessWidget {
  final Widget child;
  const WoodBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _WoodPainter(), child: child);
  }
}

class _WoodPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF5A3D24), Color(0xFF3A2616)],
        ).createShader(rect),
    );
    final stripe = Paint()..color = Colors.black.withValues(alpha: 0.12);
    for (double x = 0; x < size.width; x += 9) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 2.5, size.height), stripe);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

void showToast(BuildContext context, String message, {String? emphasis, SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.walnut,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        margin: isWide(context) ? null : toastMargin(),
        width: isWide(context) ? 480 : null,
        action: action,
        content: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(color: AppColors.ochre, shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, color: AppColors.walnut, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: message, style: AppText.sans(size: 15, color: const Color(0xFFF3E7D3), height: 1.35)),
                  if (emphasis != null)
                    TextSpan(
                      text: ' $emphasis',
                      style: AppText.sans(size: 15, weight: FontWeight.w700, color: const Color(0xFFE9B868), height: 1.35),
                    ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
}

// ---------------------------------------------------------------------------
// Responsive helpers
// ---------------------------------------------------------------------------

/// Width from which the app switches to the side navigation layout.
const double kWideBreakpoint = 840;

bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= kWideBreakpoint;

/// Centres a screen's content and caps its width on tablets and desktops.
class ResponsiveCenter extends StatelessWidget {
  final double maxWidth;
  final Widget child;
  const ResponsiveCenter({super.key, this.maxWidth = 720, required this.child});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Horizontal padding that grows a little on big screens.
double pagePadding(BuildContext context) {
  final w = MediaQuery.sizeOf(context).width;
  if (w < 360) return 18;
  if (w < 600) return 28;
  return 36;
}

/// Keeps a modal sheet at the bottom of the screen, no wider than 600.
class BottomSheetFrame extends StatelessWidget {
  final Widget child;
  const BottomSheetFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 600), child: child),
    );
  }
}
