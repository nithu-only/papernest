import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:pocketvault/core/constants/app_constants.dart';
import 'package:pocketvault/core/utils/format_utils.dart';
import 'package:pocketvault/core/utils/file_utils.dart';
import 'package:pocketvault/features/document/data/document.dart';
import 'package:pocketvault/features/document/providers/document_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final recentAsync = ref.watch(recentDocumentsProvider(6));
    final favAsync = ref.watch(favoritesProvider);
    final pinnedAsync = ref.watch(pinnedProvider);
    final statsAsync = ref.watch(categoryStatsProvider);
    final countAsync = ref.watch(totalDocumentCountProvider);
    final sizeAsync = ref.watch(totalStorageSizeProvider);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── App Bar ───────────────────────────────────────────────────────
          SliverAppBar(
            floating: true,
            snap: true,
            expandedHeight: 120,
            backgroundColor: isDark ? const Color(0xFF0F1117) : const Color(0xFFF5F7FB),
            elevation: 0,
            flexibleSpace: FlexibleSpaceBar(
              background: Padding(
                padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _greeting(),
                      style: TextStyle(
                        fontSize: 14,
                        color: scheme.onSurface.withOpacity(0.5),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'PaperNest',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: Icon(Icons.search_rounded, color: scheme.onSurface),
                onPressed: () => context.go('/search'),
              ),
              IconButton(
                icon: Icon(Icons.notifications_outlined, color: scheme.onSurface),
                onPressed: () {},
              ),
              const SizedBox(width: 4),
            ],
          ),

          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Quick Actions ─────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      _QuickAction(
                        icon: Icons.document_scanner_outlined,
                        label: 'Scan',
                        color: scheme.primary,
                        onTap: () => context.go('/scanner'),
                      ),
                      const SizedBox(width: 12),
                      _QuickAction(
                        icon: Icons.upload_file_outlined,
                        label: 'Import',
                        color: const Color(0xFF00897B),
                        onTap: () => context.push('/add-document'),
                      ),
                      const SizedBox(width: 12),
                      _QuickAction(
                        icon: Icons.folder_open_outlined,
                        label: 'All Docs',
                        color: const Color(0xFF7B1FA2),
                        onTap: () => context.go('/documents'),
                      ),
                      const SizedBox(width: 12),
                      _QuickAction(
                        icon: Icons.delete_outline,
                        label: 'Trash',
                        color: const Color(0xFF546E7A),
                        onTap: () => context.push('/trash'),
                      ),
                    ],
                  ),
                ),

                // ── Storage Stats ─────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                  child: _StorageCard(
                    countAsync: countAsync,
                    sizeAsync: sizeAsync,
                  ),
                ),

                // ── Categories ────────────────────────────────────────────
                const _SectionHeader(title: 'Categories', showAll: false),
                statsAsync.when(
                  data: (stats) => _CategoryGrid(stats: stats),
                  loading: () => _ShimmerGrid(),
                  error: (_, __) => const SizedBox(),
                ),

                // ── Pinned ────────────────────────────────────────────────
                pinnedAsync.when(
                  data: (pinned) => pinned.isEmpty
                      ? const SizedBox()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SectionHeader(
                              title: 'Pinned',
                              onSeeAll: () => context.go('/documents'),
                            ),
                            _HorizontalDocList(docs: pinned),
                          ],
                        ),
                  loading: () => const SizedBox(),
                  error: (_, __) => const SizedBox(),
                ),

                // ── Favorites ─────────────────────────────────────────────
                favAsync.when(
                  data: (favs) => favs.isEmpty
                      ? const SizedBox()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SectionHeader(
                              title: 'Favorites',
                              onSeeAll: () => context.go('/documents'),
                            ),
                            _HorizontalDocList(docs: favs),
                          ],
                        ),
                  loading: () => const SizedBox(),
                  error: (_, __) => const SizedBox(),
                ),

                // ── Recent ────────────────────────────────────────────────
                _SectionHeader(
                  title: 'Recent',
                  onSeeAll: () => context.go('/documents'),
                ),
                recentAsync.when(
                  data: (docs) => docs.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 24),
                          child: Center(
                            child: Text(
                              'No documents yet. Tap Scan or Import to add one.',
                              style: TextStyle(
                                color: scheme.onSurface.withOpacity(0.45),
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : Column(
                          children: docs
                              .map((d) => _RecentDocTile(doc: d))
                              .toList(),
                        ),
                  loading: () => _ShimmerList(),
                  error: (_, __) => const SizedBox(),
                ),

                const SizedBox(height: 100),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/scanner'),
        icon: const Icon(Icons.document_scanner_outlined),
        label: const Text('Scan'),
      ),
    );
  }
}

// ── Widgets ──────────────────────────────────────────────────────────────────

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1D26) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? const Color(0xFF2A2D38) : const Color(0xFFE8ECF4),
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StorageCard extends StatelessWidget {
  final AsyncValue<int> countAsync;
  final AsyncValue<int> sizeAsync;

  const _StorageCard({required this.countAsync, required this.sizeAsync});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final count = countAsync.valueOrNull ?? 0;
    final used = sizeAsync.valueOrNull ?? 0;
    const total = 32 * 1024 * 1024 * 1024; // 32 GB
    final progress = (used / total).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            scheme.primary.withOpacity(0.85),
            scheme.primary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Storage',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '$count ${count == 1 ? 'document' : 'documents'}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation(Colors.white),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${FormatUtils.formatFileSize(used)} used',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Text(
                '32 GB total',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onSeeAll;
  final bool showAll;

  const _SectionHeader({
    required this.title,
    this.onSeeAll,
    this.showAll = true,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 12, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
              letterSpacing: -0.2,
            ),
          ),
          if (showAll && onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'See all',
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryGrid extends ConsumerWidget {
  final Map<String, int> stats;
  const _CategoryGrid({required this.stats});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = CategoryConstants.categories;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          childAspectRatio: 0.85,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
        ),
        itemCount: cats.length,
        itemBuilder: (ctx, i) {
          final cat = cats[i];
          final key = cat['key'] as String;
          final count = stats[key] ?? 0;
          final color = cat['color'] as Color;
          final icon = cat['icon'] as IconData;

          return GestureDetector(
            onTap: () => context.go('/documents?category=$key'),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Stack(
                    children: [
                      Center(child: Icon(icon, color: color, size: 26)),
                      if (count > 0)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              count > 9 ? '9+' : '$count',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  cat['name'] as String,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HorizontalDocList extends StatelessWidget {
  final List<Document> docs;
  const _HorizontalDocList({required this.docs});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 110,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: docs.length,
        itemBuilder: (ctx, i) {
          final doc = docs[i];
          return GestureDetector(
            onTap: () => context.push('/document/${doc.id}'),
            child: Container(
              width: 90,
              margin: const EdgeInsets.only(right: 10),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: _fileColor(doc.fileType).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _fileColor(doc.fileType).withOpacity(0.2),
                      ),
                    ),
                    child: doc.fileType == DocFileType.image &&
                            File(doc.filePath).existsSync()
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Image.file(
                              File(doc.filePath),
                              fit: BoxFit.cover,
                            ),
                          )
                        : Center(
                            child: Icon(
                              doc.fileType == DocFileType.pdf
                                  ? Icons.picture_as_pdf
                                  : Icons.image_outlined,
                              color: _fileColor(doc.fileType),
                              size: 28,
                            ),
                          ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    doc.title,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Color _fileColor(DocFileType t) {
    if (t == DocFileType.pdf) return const Color(0xFFE53935);
    if (t == DocFileType.image) return const Color(0xFF1E88E5);
    return const Color(0xFF546E7A);
  }
}

class _RecentDocTile extends ConsumerWidget {
  final Document doc;
  const _RecentDocTile({required this.doc});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            color: isDark ? const Color(0xFF2A2D38) : const Color(0xFFE8ECF4),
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
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: cat.color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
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
                ],
              ),
            ),
            if (doc.isFavorite)
              Icon(Icons.favorite, size: 16, color: Colors.red.withOpacity(0.8)),
          ],
        ),
      ),
    );
  }
}

class _ShimmerGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Shimmer.fromColors(
        baseColor: isDark ? const Color(0xFF1E2130) : const Color(0xFFEEF1F8),
        highlightColor: isDark ? const Color(0xFF2A2D38) : Colors.white,
        child: GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 4,
          childAspectRatio: 0.85,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: List.generate(
            12,
            (_) => Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ),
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
      child: Column(
        children: List.generate(
          3,
          (_) => Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            height: 70,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }
}
