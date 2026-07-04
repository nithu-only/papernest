import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:pocketvault/core/constants/app_constants.dart';
import 'package:pocketvault/core/utils/format_utils.dart';
import 'package:pocketvault/core/widgets/empty_state.dart';
import 'package:pocketvault/features/document/data/document.dart';
import 'package:pocketvault/features/document/providers/document_providers.dart';

class DocumentListScreen extends ConsumerStatefulWidget {
  final String? initialCategory;
  const DocumentListScreen({super.key, this.initialCategory});

  @override
  ConsumerState<DocumentListScreen> createState() => _DocumentListScreenState();
}

class _DocumentListScreenState extends ConsumerState<DocumentListScreen> {
  bool _isGrid = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(documentFilterProvider.notifier).update(
              (s) => s.copyWith(categoryKey: widget.initialCategory),
            );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filter = ref.watch(documentFilterProvider);
    final docsAsync = ref.watch(filteredDocumentsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Documents'),
        actions: [
          IconButton(
            icon: Icon(_isGrid ? Icons.view_list_outlined : Icons.grid_view_outlined),
            onPressed: () => setState(() => _isGrid = !_isGrid),
          ),
          if (filter.hasActiveFilter)
            IconButton(
              icon: Badge(
                label: const Text(''),
                child: const Icon(Icons.filter_alt_outlined),
              ),
              onPressed: _showFilterSheet,
            )
          else
            IconButton(
              icon: const Icon(Icons.filter_alt_outlined),
              onPressed: _showFilterSheet,
            ),
        ],
      ),
      body: Column(
        children: [
          _FilterBar(filter: filter),
          Expanded(
            child: docsAsync.when(
              data: (docs) => docs.isEmpty
                  ? EmptyState(
                      icon: Icons.folder_outlined,
                      title: 'No documents',
                      subtitle: filter.hasActiveFilter
                          ? 'No documents match your filters.'
                          : 'Start by scanning or importing a document.',
                      actionLabel: filter.hasActiveFilter ? 'Clear filters' : 'Add document',
                      onAction: filter.hasActiveFilter
                          ? () => ref.read(documentFilterProvider.notifier).state =
                              const DocumentFilter()
                          : () => context.push('/add-document'),
                    )
                  : _isGrid
                      ? _GridView(docs: docs)
                      : _ListView(docs: docs),
              loading: () => _ShimmerList(),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddMenu(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.document_scanner_outlined),
            title: const Text('Scan Document'),
            onTap: () {
              Navigator.pop(context);
              context.go('/scanner');
            },
          ),
          ListTile(
            leading: const Icon(Icons.upload_file_outlined),
            title: const Text('Import from Gallery / Files'),
            onTap: () {
              Navigator.pop(context);
              context.push('/add-document');
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _FilterSheet(),
    );
  }
}

class _FilterBar extends ConsumerWidget {
  final DocumentFilter filter;
  const _FilterBar({required this.filter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final chips = <Widget>[];

    if (filter.hasActiveFilter) {
      chips.add(
        ActionChip(
          avatar: const Icon(Icons.close, size: 14),
          label: const Text('Clear'),
          onPressed: () => ref.read(documentFilterProvider.notifier).state =
              const DocumentFilter(),
        ),
      );
    }

    // Sort chip
    chips.add(
      ChoiceChip(
        label: Text(_sortLabel(filter.sort)),
        selected: filter.sort != 'newest',
        onSelected: (_) => _showSortPicker(context, ref),
      ),
    );

    // Category chip
    if (filter.categoryKey != null) {
      chips.add(
        Chip(
          label: Text(CategoryConstants.nameForKey(filter.categoryKey!)),
          onDeleted: () => ref
              .read(documentFilterProvider.notifier)
              .update((s) => s.copyWith(categoryKey: null)),
        ),
      );
    }

    // File type chip
    if (filter.fileTypeKey != null) {
      chips.add(
        Chip(
          label: Text(filter.fileTypeKey!.toUpperCase()),
          onDeleted: () => ref
              .read(documentFilterProvider.notifier)
              .update((s) => s.copyWith(fileTypeKey: null)),
        ),
      );
    }

    if (filter.isFavorite == true) {
      chips.add(
        Chip(
          label: const Text('Favorites'),
          onDeleted: () => ref
              .read(documentFilterProvider.notifier)
              .update((s) => s.copyWith(isFavorite: null)),
        ),
      );
    }

    if (filter.isPinned == true) {
      chips.add(
        Chip(
          label: const Text('Pinned'),
          onDeleted: () => ref
              .read(documentFilterProvider.notifier)
              .update((s) => s.copyWith(isPinned: null)),
        ),
      );
    }

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: chips
            .map((c) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: c,
                ))
            .toList(),
      ),
    );
  }

  String _sortLabel(String sort) {
    switch (sort) {
      case 'oldest':
        return 'Oldest first';
      case 'name_asc':
        return 'A → Z';
      case 'name_desc':
        return 'Z → A';
      case 'size_asc':
        return 'Smallest';
      case 'size_desc':
        return 'Largest';
      default:
        return 'Newest first';
    }
  }

  void _showSortPicker(BuildContext context, WidgetRef ref) {
    final options = {
      'newest': 'Newest first',
      'oldest': 'Oldest first',
      'name_asc': 'Name A → Z',
      'name_desc': 'Name Z → A',
      'size_asc': 'Smallest first',
      'size_desc': 'Largest first',
    };
    final current = ref.read(documentFilterProvider).sort;
    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Sort by',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ),
          ...options.entries.map(
            (e) => RadioListTile<String>(
              value: e.key,
              groupValue: current,
              title: Text(e.value),
              onChanged: (v) {
                if (v != null) {
                  ref
                      .read(documentFilterProvider.notifier)
                      .update((s) => s.copyWith(sort: v));
                }
                Navigator.pop(_);
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _FilterSheet extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(documentFilterProvider);
    final scheme = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (ctx, sc) => Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Filters',
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                TextButton(
                  onPressed: () {
                    ref.read(documentFilterProvider.notifier).state =
                        const DocumentFilter();
                    Navigator.pop(context);
                  },
                  child: const Text('Clear all'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: sc,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                const Text('File Type',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    _FilterChip(
                      label: 'PDF',
                      selected: filter.fileTypeKey == 'pdf',
                      onSelected: (v) => ref
                          .read(documentFilterProvider.notifier)
                          .update((s) =>
                              s.copyWith(fileTypeKey: v ? 'pdf' : null)),
                    ),
                    _FilterChip(
                      label: 'Image',
                      selected: filter.fileTypeKey == 'image',
                      onSelected: (v) => ref
                          .read(documentFilterProvider.notifier)
                          .update((s) =>
                              s.copyWith(fileTypeKey: v ? 'image' : null)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Quick Filters',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    _FilterChip(
                      label: 'Favorites',
                      selected: filter.isFavorite == true,
                      onSelected: (v) => ref
                          .read(documentFilterProvider.notifier)
                          .update((s) =>
                              s.copyWith(isFavorite: v ? true : null)),
                    ),
                    _FilterChip(
                      label: 'Pinned',
                      selected: filter.isPinned == true,
                      onSelected: (v) => ref
                          .read(documentFilterProvider.notifier)
                          .update((s) =>
                              s.copyWith(isPinned: v ? true : null)),
                    ),
                    _FilterChip(
                      label: 'Scanned',
                      selected: filter.isScanned == true,
                      onSelected: (v) => ref
                          .read(documentFilterProvider.notifier)
                          .update((s) =>
                              s.copyWith(isScanned: v ? true : null)),
                    ),
                    _FilterChip(
                      label: 'Large files',
                      selected: filter.isLargeFile == true,
                      onSelected: (v) => ref
                          .read(documentFilterProvider.notifier)
                          .update((s) =>
                              s.copyWith(isLargeFile: v ? true : null)),
                    ),
                    _FilterChip(
                      label: 'Small files',
                      selected: filter.isLargeFile == false,
                      onSelected: (v) => ref
                          .read(documentFilterProvider.notifier)
                          .update((s) =>
                              s.copyWith(isLargeFile: v ? false : null)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Category',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: CategoryConstants.categories
                      .map(
                        (c) => _FilterChip(
                          label: c['name'] as String,
                          selected: filter.categoryKey == c['key'],
                          onSelected: (v) => ref
                              .read(documentFilterProvider.notifier)
                              .update((s) => s.copyWith(
                                  categoryKey:
                                      v ? c['key'] as String : null)),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  const _FilterChip(
      {required this.label,
      required this.selected,
      required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
    );
  }
}

class _ListView extends ConsumerWidget {
  final List<Document> docs;
  const _ListView({required this.docs});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(filteredDocumentsProvider);
      },
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 4, bottom: 100),
        itemCount: docs.length,
        itemBuilder: (ctx, i) {
          final doc = docs[i];
          return _DocTile(
            doc: doc,
            onTap: () => context.push('/document/${doc.id}'),
            onFavorite: () =>
                ref.read(documentRepositoryProvider).toggleFavorite(doc.id),
            onPin: () =>
                ref.read(documentRepositoryProvider).togglePinned(doc.id),
            onDelete: () => _confirmTrash(context, ref, doc),
          );
        },
      ),
    );
  }

  void _confirmTrash(BuildContext ctx, WidgetRef ref, Document doc) {
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('Move to Trash?'),
        content: Text('Move "${doc.title}" to trash?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(_),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              Navigator.pop(_);
              ref
                  .read(documentRepositoryProvider)
                  .moveToTrash(doc.id);
            },
            child: const Text('Move to Trash'),
          ),
        ],
      ),
    );
  }
}

class _DocTile extends StatelessWidget {
  final Document doc;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final VoidCallback onPin;
  final VoidCallback onDelete;

  const _DocTile({
    required this.doc,
    required this.onTap,
    required this.onFavorite,
    required this.onPin,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cat = doc.category;
    final fileColor = doc.fileType == DocFileType.pdf
        ? const Color(0xFFE53935)
        : doc.fileType == DocFileType.image
            ? const Color(0xFF1E88E5)
            : const Color(0xFF546E7A);

    return GestureDetector(
      onLongPress: () => _showContextMenu(context),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1D26) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark
                ? const Color(0xFF2A2D38)
                : const Color(0xFFE8ECF4),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: fileColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: doc.fileType == DocFileType.image &&
                          File(doc.filePath).existsSync()
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child:
                              Image.file(File(doc.filePath), fit: BoxFit.cover),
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
                                horizontal: 7, vertical: 2),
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
                          Text(
                            FormatUtils.formatFileSize(doc.fileSize),
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurface.withOpacity(0.4),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            FormatUtils.formatRelativeDate(doc.dateAdded),
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurface.withOpacity(0.35),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: onFavorite,
                      child: Icon(
                        doc.isFavorite
                            ? Icons.favorite
                            : Icons.favorite_border,
                        size: 18,
                        color: doc.isFavorite
                            ? Colors.red
                            : scheme.onSurface.withOpacity(0.3),
                      ),
                    ),
                    if (doc.isPinned) ...[
                      const SizedBox(height: 4),
                      Icon(Icons.push_pin, size: 14, color: scheme.primary),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showContextMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(doc.title,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
          ListTile(
            leading: const Icon(Icons.open_in_new_outlined),
            title: const Text('View'),
            onTap: () {
              Navigator.pop(_);
              context.push('/document/${doc.id}');
            },
          ),
          ListTile(
            leading: Icon(doc.isFavorite
                ? Icons.favorite_border
                : Icons.favorite_outlined),
            title: Text(doc.isFavorite
                ? 'Remove from Favorites'
                : 'Add to Favorites'),
            onTap: () {
              Navigator.pop(_);
              onFavorite();
            },
          ),
          ListTile(
            leading: Icon(
                doc.isPinned ? Icons.push_pin_outlined : Icons.push_pin),
            title: Text(doc.isPinned ? 'Unpin' : 'Pin to top'),
            onTap: () {
              Navigator.pop(_);
              onPin();
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Colors.red),
            title: const Text('Move to Trash',
                style: TextStyle(color: Colors.red)),
            onTap: () {
              Navigator.pop(_);
              onDelete();
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _GridView extends ConsumerWidget {
  final List<Document> docs;
  const _GridView({required this.docs});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.8,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: docs.length,
      itemBuilder: (ctx, i) {
        final doc = docs[i];
        final cat = doc.category;
        final fileColor = doc.fileType == DocFileType.pdf
            ? const Color(0xFFE53935)
            : doc.fileType == DocFileType.image
                ? const Color(0xFF1E88E5)
                : const Color(0xFF546E7A);
        return GestureDetector(
          onTap: () => context.push('/document/${doc.id}'),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF1A1D26)
                  : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color:
                    Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF2A2D38)
                        : const Color(0xFFE8ECF4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: fileColor.withOpacity(0.08),
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(15)),
                    ),
                    child: doc.fileType == DocFileType.image &&
                            File(doc.filePath).existsSync()
                        ? ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(15)),
                            child: Image.file(File(doc.filePath),
                                fit: BoxFit.cover,
                                width: double.infinity),
                          )
                        : Center(
                            child: Icon(
                              doc.fileType == DocFileType.pdf
                                  ? Icons.picture_as_pdf
                                  : Icons.insert_drive_file_outlined,
                              color: fileColor,
                              size: 40,
                            ),
                          ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc.title,
                        style: TextStyle(
                          fontSize: 13,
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
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  color: cat.color),
                            ),
                          ),
                          const Spacer(),
                          if (doc.isFavorite)
                            const Icon(Icons.favorite,
                                size: 12, color: Colors.red),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ShimmerList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF1E2130) : const Color(0xFFEEF1F8),
      highlightColor: isDark ? const Color(0xFF2A2D38) : Colors.white,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        itemBuilder: (_, __) => Container(
          height: 72,
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
