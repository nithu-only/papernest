import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pocketvault/core/utils/format_utils.dart';
import 'package:pocketvault/features/document/data/document.dart';
import 'package:pocketvault/features/document/providers/document_providers.dart';

class DocumentDetailScreen extends ConsumerWidget {
  final int documentId;
  const DocumentDetailScreen({super.key, required this.documentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docAsync = ref.watch(documentByIdProvider(documentId));

    return docAsync.when(
      data: (doc) => doc == null
          ? Scaffold(
              appBar: AppBar(),
              body: const Center(child: Text('Document not found')),
            )
          : _DetailBody(doc: doc),
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _DetailBody extends ConsumerStatefulWidget {
  final Document doc;
  const _DetailBody({required this.doc});

  @override
  ConsumerState<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends ConsumerState<_DetailBody> {
  bool _ocrExpanded = false;

  @override
  Widget build(BuildContext context) {
    final doc = widget.doc;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cat = doc.category;
    final fileColor = doc.fileType == DocFileType.pdf
        ? const Color(0xFFE53935)
        : doc.fileType == DocFileType.image
            ? const Color(0xFF1E88E5)
            : const Color(0xFF546E7A);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── App Bar ──────────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: isDark ? const Color(0xFF0F1117) : const Color(0xFFF5F7FB),
            actions: [
              IconButton(
                icon: Icon(
                  doc.isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: doc.isFavorite ? Colors.red : null,
                ),
                onPressed: () => ref
                    .read(documentRepositoryProvider)
                    .toggleFavorite(doc.id),
              ),
              IconButton(
                icon: Icon(
                  doc.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                  color: doc.isPinned ? scheme.primary : null,
                ),
                onPressed: () =>
                    ref.read(documentRepositoryProvider).togglePinned(doc.id),
              ),
              PopupMenuButton(
                itemBuilder: (_) => [
                  PopupMenuItem(
                    child: const ListTile(
                      leading: Icon(Icons.share_outlined),
                      title: Text('Share'),
                      contentPadding: EdgeInsets.zero,
                    ),
                    onTap: () => _share(doc),
                  ),
                  PopupMenuItem(
                    child: const ListTile(
                      leading: Icon(Icons.delete_outline, color: Colors.red),
                      title: Text('Move to Trash',
                          style: TextStyle(color: Colors.red)),
                      contentPadding: EdgeInsets.zero,
                    ),
                    onTap: () => _moveToTrash(context, ref, doc),
                  ),
                ],
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                color: fileColor.withOpacity(0.08),
                child: doc.fileType == DocFileType.image &&
                        File(doc.filePath).existsSync()
                    ? Image.file(
                        File(doc.filePath),
                        fit: BoxFit.cover,
                        width: double.infinity,
                      )
                    : Center(
                        child: Icon(
                          doc.fileType == DocFileType.pdf
                              ? Icons.picture_as_pdf
                              : Icons.insert_drive_file_outlined,
                          size: 72,
                          color: fileColor.withOpacity(0.5),
                        ),
                      ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Title + Category ──────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc.title,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: cat.color.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(cat.icon, size: 14, color: cat.color),
                                const SizedBox(width: 5),
                                Text(
                                  cat.displayName,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: cat.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: fileColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              doc.fileType.displayName,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: fileColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Expiry warning ────────────────────────────────────────
                if (doc.isExpiringSoon || doc.isExpired)
                  Container(
                    margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (doc.isExpired ? Colors.red : Colors.orange)
                          .withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (doc.isExpired ? Colors.red : Colors.orange)
                            .withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: doc.isExpired ? Colors.red : Colors.orange,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            doc.isExpired
                                ? 'This document has expired.'
                                : 'Expires on ${FormatUtils.formatDate(doc.expiryDate!)}',
                            style: TextStyle(
                              fontSize: 13,
                              color: doc.isExpired ? Colors.red : Colors.orange,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // ── Tags ─────────────────────────────────────────────────
                if (doc.tags.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: doc.tags
                          .map((t) => Chip(
                                label: Text(t),
                                labelStyle: const TextStyle(fontSize: 12),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ))
                          .toList(),
                    ),
                  ),

                const SizedBox(height: 20),

                // ── Info Cards ───────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      _InfoCard(
                        title: 'File Information',
                        children: [
                          _InfoRow('File name', doc.originalFileName),
                          _InfoRow('File size', FormatUtils.formatFileSize(doc.fileSize)),
                          _InfoRow('Type', doc.fileType.displayName),
                          if (doc.pageCount > 1)
                            _InfoRow('Pages', '${doc.pageCount}'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _InfoCard(
                        title: 'Dates',
                        children: [
                          _InfoRow('Added', FormatUtils.formatDateTime(doc.dateAdded)),
                          if (doc.dateModified != null)
                            _InfoRow('Modified',
                                FormatUtils.formatDateTime(doc.dateModified!)),
                          if (doc.expiryDate != null)
                            _InfoRow(
                              'Expiry',
                              FormatUtils.formatDate(doc.expiryDate!),
                              valueColor: doc.isExpired
                                  ? Colors.red
                                  : doc.isExpiringSoon
                                      ? Colors.orange
                                      : null,
                            ),
                        ],
                      ),
                      if (doc.description != null || doc.notes != null) ...[
                        const SizedBox(height: 12),
                        _InfoCard(
                          title: 'Notes',
                          children: [
                            if (doc.description != null)
                              _InfoRow('Description', doc.description!),
                            if (doc.notes != null)
                              _InfoRow('Notes', doc.notes!),
                          ],
                        ),
                      ],
                      if (doc.ocrProcessed && doc.ocrText != null) ...[
                        const SizedBox(height: 12),
                        _OcrCard(text: doc.ocrText!),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 100),
              ],
            ),
          ),
        ],
      ),

      // ── Action Buttons ────────────────────────────────────────────────
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1D26) : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark
                  ? const Color(0xFF2A2D38)
                  : const Color(0xFFE8ECF4),
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: () =>
                    context.push('/document/${doc.id}/view', extra: doc),
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: const Text('View'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _share(doc),
                icon: const Icon(Icons.share_outlined, size: 16),
                label: const Text('Share'),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton(
              onPressed: () => _moveToTrash(context, ref, doc),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red, width: 1),
              ),
              child: const Icon(Icons.delete_outline, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  void _share(Document doc) {
    Share.shareXFiles([XFile(doc.filePath)], text: doc.title);
  }

  void _moveToTrash(BuildContext context, WidgetRef ref, Document doc) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Move to Trash'),
        content: Text('Move "${doc.title}" to trash?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(_),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(_);
              ref.read(documentRepositoryProvider).moveToTrash(doc.id);
              context.pop();
            },
            child: const Text('Move to Trash'),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _InfoCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1D26) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF2A2D38) : const Color(0xFFE8ECF4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _InfoRow(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurface.withOpacity(0.5),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: valueColor ?? scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OcrCard extends StatefulWidget {
  final String text;
  const _OcrCard({required this.text});

  @override
  State<_OcrCard> createState() => _OcrCardState();
}

class _OcrCardState extends State<_OcrCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1D26) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF2A2D38) : const Color(0xFFE8ECF4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'OCR Text',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface.withOpacity(0.5),
                  ),
                ),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: scheme.onSurface.withOpacity(0.5),
                ),
              ],
            ),
            if (_expanded) ...[
              const SizedBox(height: 12),
              Text(
                widget.text,
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurface,
                  height: 1.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
