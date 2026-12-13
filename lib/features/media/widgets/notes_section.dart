import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../models/note.dart';
import '../../../providers/attachments_provider.dart';

/// Notes list + "Add" for a stop or an activity.
class NotesSection extends ConsumerWidget {
  const NotesSection({super.key, required this.target});
  final AttachTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final notes = ref.watch(notesProvider(target));
    final notifier = ref.read(notesProvider(target).notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Notes',
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
            TextButton.icon(
              onPressed: () => _showNoteSheet(
                context,
                onSave: (content) => notifier.add(content),
              ),
              icon: const Icon(Icons.note_add_outlined, size: 18),
              label: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        notes.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text('Could not load notes: $e'),
          data: (list) {
            if (list.isEmpty) {
              return Text('No notes yet.', style: text.bodyMedium?.copyWith(color: muted));
            }
            return Column(
              children: [
                for (final n in list) ...[
                  _NoteCard(
                    note: n,
                    onTap: () => _showNoteSheet(
                      context,
                      existing: n,
                      onSave: (content) => notifier.edit(n, content),
                      onDelete: () => notifier.remove(n.id),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.note, required this.onTap});
  final Note note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(note.content, maxLines: 8, overflow: TextOverflow.ellipsis, style: text.bodyMedium),
              const SizedBox(height: 8),
              Text(DateFormat('d MMM y · h:mm a').format(note.updatedAt),
                  style: text.labelSmall?.copyWith(color: muted)),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showNoteSheet(
  BuildContext context, {
  Note? existing,
  required Future<void> Function(String content) onSave,
  Future<void> Function()? onDelete,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _NoteSheet(existing: existing, onSave: onSave, onDelete: onDelete),
  );
}

class _NoteSheet extends StatefulWidget {
  const _NoteSheet({this.existing, required this.onSave, this.onDelete});
  final Note? existing;
  final Future<void> Function(String content) onSave;
  final Future<void> Function()? onDelete;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  late final _controller = TextEditingController(text: widget.existing?.content ?? '');
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final content = _controller.text.trim();
    if (content.isEmpty || _busy) return;
    setState(() => _busy = true);
    await widget.onSave(content);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    if (_busy) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this note?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    await widget.onDelete!();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            minLines: 4,
            maxLines: 10,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Write a note...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (widget.onDelete != null)
                TextButton.icon(
                  onPressed: _busy ? null : _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                ),
              const Spacer(),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(widget.existing == null ? 'Add note' : 'Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
