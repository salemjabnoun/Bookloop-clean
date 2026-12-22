import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Photos (profile pictures, book covers) live in Firestore as small JPEGs in
/// `images/{id}`. Cloud Storage needs the paid Blaze plan; this keeps BookLoop
/// on the free Spark plan. Pictures are shrunk when picked, so each document
/// stays far below Firestore's 1 MiB limit.
class ImageStore {
  static const maxBytes = 700 * 1024;
  static final _cache = <String, Future<Uint8List?>>{};

  static Future<Uint8List?> load(String id) => _cache.putIfAbsent(id, () async {
        try {
          final doc = await FirebaseFirestore.instance.doc('images/$id').get();
          final data = doc.data()?['data'];
          return data is Blob ? data.bytes : null;
        } catch (_) {
          // Let the next build try again.
          Future.microtask(() => _cache.remove(id));
          return null;
        }
      });

  static void remember(String id, Uint8List bytes) => _cache[id] = SynchronousFuture(bytes);
}

/// Shows a stored photo, or nothing while it loads or when it is missing.
class StoredImage extends StatelessWidget {
  final String id;
  final BoxFit fit;
  final String? semanticLabel;

  const StoredImage(this.id, {super.key, this.fit = BoxFit.cover, this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: ImageStore.load(id),
      builder: (context, snap) {
        final bytes = snap.data;
        if (bytes == null) return const SizedBox.shrink();
        return Image.memory(
          bytes,
          fit: fit,
          gaplessPlayback: true,
          semanticLabel: semanticLabel,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        );
      },
    );
  }
}
