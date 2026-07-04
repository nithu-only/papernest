import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pocketvault/core/utils/format_utils.dart';
import 'package:pocketvault/core/widgets/empty_state.dart';
import 'package:pocketvault/features/document/data/document.dart';
import 'package:pocketvault/features/document/providers/document_providers.dart';

class TrashScreen extends ConsumerWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trashAsync = ref.watch(trashProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trash'),
        actions: [
          trashAsync.when(
            data: (docs) => docs.isEmpty
                ? const SizedBox()
                : TextButton(
                    onPressed: () => _confirmEmptyTrash(context, ref),
                    child: const Text('Empty',
                        style: TextStyle(color: Colors.red)),
                  ),
            loading: () => const SizedBox(),
            error: (_, __) => const SizedBox(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Info banner
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline,
                    color: Colors.orange, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Items are permanently deleted after 30 days',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.orange.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: trashAsync.when(
              data: (docs) => docs.isEmpty
                  ? const EmptyState(
                      icon: Icons.delete_outline,
                      title: 'Trash is empty',
                      subtitle: 'Deleted documents will appear here',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(top: 8, bottom: 100),
                      itemCount: docs.length,
                      itemBuilder: (ctx, i) => _TrashTile(doc: docs[i]),
                    ),
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmEmptyTrash(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Empty Trash?'),
        content: const Text(
            'This will permanently delete all items in trash. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(_),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(_);
              ref.read(documentRepositoryProvider).emptyTrash();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Trash emptied')),
              );
            },
            child: const Text('Empty Trash'),
          ),
        ],
      ),
    );
  }
}

class _TrashTile extends ConsumerWidget {
  final Document doc;
  const _TrashTile({required this.doc});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cat = doc.category;
    final fileColor = doc.fileType == DocFileType.pdf
        ? const Color(0xFFE53935)
        : const Color(0xFF1E88E5);
    final daysLeft = doc.trashDaysRemaining;
    final isUrgent = daysLeft <= 3;

    return Dismissible(
      key: Key('trash_${doc.id}'),
      background: _swipeBg(
          Icons.restore, 'Restore', Colors.green, Alignment.centerLeft),
      secondaryBackground: _swipeBg(
          Icons.delete_forever, 'Delete', Colors.red, Alignment.centerRight),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await ref.read(documentRepositoryProvider).restoreFromTrash(doc.id);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('"${doc.title}" restored')),
            );
          }
          return false;
        } else {
          return await _confirmDelete(context, ref, doc);
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1D26) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isUrgent
                ? Colors.red.withOpacity(0.3)
                : isDark
                    ? const Color(0xFF2A2D38)
                    : const Color(0xFFE8ECF4),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: fileColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: doc.fileType == DocFileType.image &&
                      File(doc.filePath).existsSync()
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: Image.file(File(doc.filePath), fit: BoxFit.cover),
                    )
                  : Center(
                      child: Icon(
                        doc.fileType == DocFileType.pdf
                            ? Icons.picture_as_pdf
                            : Icons.image_outlined,
                        color: fileColor,
                        size: 22,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doc.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: cat.color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          cat.displayName,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: cat.color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.timer_outlined,
                        size: 12,
                        color: isUrgent
                            ? Colors.red
                            : scheme.onSurface.withOpacity(0.4),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        doc.deletedAt != null
                            ? FormatUtils.formatTrashDeletion(doc.deletedAt!)
                            : 'Deletes soon',
                        style: TextStyle(
                          fontSize: 11,
                          color: isUrgent
                              ? Colors.red
                              : scheme.onSurface.withOpacity(0.4),
                          fontWeight: isUrgent ? FontWeight.w600 : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton(
              itemBuilder: (_) => [
                PopupMenuItem(
                  child: const Row(
                    children: [
                      Icon(Icons.restore, size: 18),
                      SizedBox(width: 10),
                      Text('Restore'),
                    ],
                  ),
                  onTap: () async {
                    await ref
                        .read(documentRepositoryProvider)
                        .restoreFromTrash(doc.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('"${doc.title}" restored')),
                      );
                    }
                  },
                ),
                PopupMenuItem(
                  child: const Row(
                    children: [
                      Icon(Icons.delete_forever, size: 18, color: Colors.red),
                      SizedBox(width: 10),
                      Text('Delete Permanently',
                          style: TextStyle(color: Colors.red)),
                    ],
                  ),
                  onTap: () => _confirmDelete(context, ref, doc),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _swipeBg(
      IconData icon, String label, Color color, Alignment alignment) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (alignment == Alignment.centerLeft) ...[
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w600)),
          ] else ...[
            Text(label,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w600)),
            const SizedBox(width: 8),
            Icon(icon, color: color),
          ],
        ],
      ),
    );
  }

  Future<bool> _confirmDelete(
      BuildContext context, WidgetRef ref, Document doc) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Permanently?'),
        content: Text(
            '"${doc.title}" will be permanently deleted and cannot be recovered.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(_, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(_, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (result == true) {
      await ref.read(documentRepositoryProvider).permanentlyDelete(doc.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('"${doc.title}" permanently deleted')),
        );
      }
    }
    return false;
  }
}
