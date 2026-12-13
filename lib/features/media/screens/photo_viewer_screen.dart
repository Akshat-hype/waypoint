import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/attachments_provider.dart';
import '../widgets/photo_image.dart';

class PhotoViewerScreen extends ConsumerStatefulWidget {
  const PhotoViewerScreen({super.key, required this.target, required this.initialIndex});

  final AttachTarget target;
  final int initialIndex;

  @override
  ConsumerState<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends ConsumerState<PhotoViewerScreen> {
  late final PageController _controller =
      PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final photos = ref.read(photosProvider(widget.target)).valueOrNull ?? const [];
    if (photos.isEmpty) return;
    final photo = photos[_index.clamp(0, photos.length - 1)];

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this photo?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final notifier = ref.read(photosProvider(widget.target).notifier);
    await notifier.remove(photo);
    if (!mounted) return;

    final left = ref.read(photosProvider(widget.target)).valueOrNull?.length ?? 0;
    if (left == 0) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final photos = ref.watch(photosProvider(widget.target)).valueOrNull ?? const [];
    final current = photos.isEmpty ? 0 : _index.clamp(0, photos.length - 1);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(photos.isEmpty ? '' : '${current + 1} / ${photos.length}'),
        actions: [
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: _delete,
          ),
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: photos.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (context, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: Center(child: PhotoImage(photos[i].url, fit: BoxFit.contain)),
        ),
      ),
    );
  }
}
