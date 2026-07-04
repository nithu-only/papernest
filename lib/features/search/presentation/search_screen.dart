import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pocketvault/core/utils/format_utils.dart';
import 'package:pocketvault/features/document/data/document.dart';
import 'package:pocketvault/features/document/providers/document_providers.dart';

final _searchQueryProvider = StateProvider<String>((ref) => '');
final _searchResultsProvider =
    FutureProvider.autoDispose.family<List<Document>, String>((ref, q) async {
  if (q.trim().isEmpty) return [];
  return ref.watch(documentRepositoryProvider).search(q);
});

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final List<String> _recent = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _search(String q) {
    ref.read(_searchQueryProvider.notifier).state = q;
    if (q.trim().isNotEmpty && !_recent.contains(q.trim())) {
      setState(() {
        _recent.insert(0, q.trim());
        if (_recent.length > 8) _recent.removeLast();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final query = ref.watch(_searchQueryProvider);
    final resultsAsync = ref.watch(_searchResultsProvider(query));

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 8),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            onChanged: _search,
            onSubmitted: _search,
            decoration: InputDecoration(
              hintText: 'Search documents...',
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              contentPadding: EdgeInsets.zero,
              suffixIcon: query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _controller.clear();
                        ref.read(_searchQueryProvider.notifier).state = '';
                      },
                    )
                  : null,
            ),
            style: TextStyle(
              fontSize: 17,
              color: scheme.onSurface,
            ),
            autofocus: true,
          ),
        ),
      ),
      body: query.isEmpty
          ? _EmptySearch(
              recent: _recent,
              onRecent: (q) {
                _controller.text = q;
                _search(q);
              },
              onClearRecent: () => setState(() => _recent.clear()),
            )
          : resultsAsync.when(
              data: (docs) => docs.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search_off,
                              size: 56,
                              color: scheme.onSurface.withOpacity(0.2)),
                          const SizedBox(height: 16),
                          Text(
                            'No results for "$query"',
                            style: TextStyle(
                              fontSize: 16,
                              color: scheme.onSurface.withOpacity(0.5),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(top: 8, bottom: 100),
                      itemCount: docs.length,
                      itemBuilder: (ctx, i) => _SearchResultTile(
                        doc: docs[i],
                        query: query,
                      ),
                    ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
    );
  }
}

class _EmptySearch extends StatelessWidget {
  final List<String> recent;
  final ValueChanged<String> onRecent;
  final VoidCallback onClearRecent;

  const _EmptySearch({
    required this.recent,
    required this.onRecent,
    required this.onClearRecent,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (recent.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search,
                size: 64, color: scheme.onSurface.withOpacity(0.15)),
            const SizedBox(height: 16),
            Text(
              'Search your documents',
              style: TextStyle(
                fontSize: 16,
                color: scheme.onSurface.withOpacity(0.4),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Search by title, OCR text, description, or tags',
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurface.withOpacity(0.3),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Searches',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface.withOpacity(0.5),
                ),
              ),
              TextButton(
                onPressed: onClearRecent,
                child: const Text('Clear',
                    style: TextStyle(fontSize: 13)),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: recent.length,
            itemBuilder: (ctx, i) => ListTile(
              leading: Icon(Icons.history,
                  color: scheme.onSurface.withOpacity(0.4)),
              title: Text(recent[i]),
              trailing: Icon(Icons.north_west,
                  size: 14, color: scheme.onSurface.withOpacity(0.3)),
              onTap: () => onRecent(recent[i]),
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  final Document doc;
  final String query;

  const _SearchResultTile({required this.doc, required this.query});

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
      onTap: () => context.push('/document/${doc.id}'),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1D26) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark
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
                            : Icons.insert_drive_file_outlined,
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
                  _HighlightText(
                    text: doc.title,
                    query: query,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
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
                      Text(
                        FormatUtils.formatRelativeDate(doc.dateAdded),
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurface.withOpacity(0.4),
                        ),
                      ),
                    ],
                  ),
                  if (doc.ocrText != null &&
                      doc.ocrText!.toLowerCase().contains(query.toLowerCase()))
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: _HighlightText(
                        text: _excerpt(doc.ocrText!, query),
                        query: query,
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurface.withOpacity(0.4),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _excerpt(String text, String query) {
    final idx = text.toLowerCase().indexOf(query.toLowerCase());
    if (idx == -1) return text.substring(0, text.length.clamp(0, 80));
    final start = (idx - 20).clamp(0, text.length);
    final end = (idx + query.length + 40).clamp(0, text.length);
    return (start > 0 ? '...' : '') +
        text.substring(start, end) +
        (end < text.length ? '...' : '');
  }
}

class _HighlightText extends StatelessWidget {
  final String text;
  final String query;
  final TextStyle? style;

  const _HighlightText(
      {required this.text, required this.query, this.style});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (query.isEmpty) return Text(text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis);

    final spans = <TextSpan>[];
    final lower = text.toLowerCase();
    final lowerQ = query.toLowerCase();
    int start = 0;

    while (true) {
      final idx = lower.indexOf(lowerQ, start);
      if (idx == -1) {
        spans.add(TextSpan(text: text.substring(start)));
        break;
      }
      if (idx > start) {
        spans.add(TextSpan(text: text.substring(start, idx)));
      }
      spans.add(TextSpan(
        text: text.substring(idx, idx + query.length),
        style: TextStyle(
          backgroundColor: scheme.primary.withOpacity(0.2),
          color: scheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ));
      start = idx + query.length;
    }

    return RichText(
      text: TextSpan(style: style, children: spans),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
