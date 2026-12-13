import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../providers/attachments_provider.dart';

/// Shows a stored photo: a local file (relative path) or, later, a remote URL.
class PhotoImage extends ConsumerWidget {
  const PhotoImage(this.url, {super.key, this.fit = BoxFit.cover, this.cacheWidth});

  final String url;
  final BoxFit fit;
  final int? cacheWidth;

  Widget _broken(BuildContext context) => Container(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        alignment: Alignment.center,
        child: const Icon(Icons.broken_image_outlined),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (url.startsWith('http')) {
      return Image.network(url,
          fit: fit,
          cacheWidth: cacheWidth,
          errorBuilder: (_, __, ___) => _broken(context));
    }

    return ref.watch(docsDirProvider).when(
          data: (base) => Image.file(
            File(p.join(base, url)),
            fit: fit,
            cacheWidth: cacheWidth,
            errorBuilder: (_, __, ___) => _broken(context),
          ),
          loading: () => const ColoredBox(color: Colors.black12),
          error: (_, __) => _broken(context),
        );
  }
}
