import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketvault/core/database/isar_service.dart';
import 'package:pocketvault/features/document/data/document.dart';
import 'package:pocketvault/features/document/data/document_repository.dart';

final documentRepositoryProvider = Provider<DocumentRepository>((ref) {
  final isar = ref.watch(isarProvider);
  return DocumentRepository(isar);
});

final allDocumentsProvider = StreamProvider<List<Document>>((ref) {
  return ref.watch(documentRepositoryProvider).watchAll();
});

final recentDocumentsProvider =
    StreamProvider.family<List<Document>, int>((ref, limit) {
  return ref.watch(documentRepositoryProvider).watchRecent(limit: limit);
});

final categoryDocumentsProvider =
    StreamProvider.family<List<Document>, String>((ref, categoryKey) {
  return ref.watch(documentRepositoryProvider).watchCategory(categoryKey);
});

final favoritesProvider = StreamProvider<List<Document>>((ref) {
  return ref.watch(documentRepositoryProvider).watchFavorites();
});

final pinnedProvider = StreamProvider<List<Document>>((ref) {
  return ref.watch(documentRepositoryProvider).watchPinned();
});

final trashProvider = StreamProvider<List<Document>>((ref) {
  return ref.watch(documentRepositoryProvider).watchTrash();
});

final categoryStatsProvider =
    FutureProvider<Map<String, int>>((ref) async {
  ref.watch(allDocumentsProvider);
  return ref.watch(documentRepositoryProvider).getCategoryStats();
});

final totalDocumentCountProvider = FutureProvider<int>((ref) async {
  ref.watch(allDocumentsProvider);
  return ref.watch(documentRepositoryProvider).getTotalCount();
});

final totalStorageSizeProvider = FutureProvider<int>((ref) async {
  ref.watch(allDocumentsProvider);
  return ref.watch(documentRepositoryProvider).getTotalSize();
});

// Filter state
class DocumentFilter {
  final String? categoryKey;
  final String? fileTypeKey;
  final bool? isFavorite;
  final bool? isPinned;
  final bool? isScanned;
  final bool? isLargeFile;
  final String sort;

  const DocumentFilter({
    this.categoryKey,
    this.fileTypeKey,
    this.isFavorite,
    this.isPinned,
    this.isScanned,
    this.isLargeFile,
    this.sort = 'newest',
  });

  DocumentFilter copyWith({
    Object? categoryKey = _sentinel,
    Object? fileTypeKey = _sentinel,
    Object? isFavorite = _sentinel,
    Object? isPinned = _sentinel,
    Object? isScanned = _sentinel,
    Object? isLargeFile = _sentinel,
    String? sort,
  }) {
    return DocumentFilter(
      categoryKey: categoryKey == _sentinel
          ? this.categoryKey
          : categoryKey as String?,
      fileTypeKey: fileTypeKey == _sentinel
          ? this.fileTypeKey
          : fileTypeKey as String?,
      isFavorite:
          isFavorite == _sentinel ? this.isFavorite : isFavorite as bool?,
      isPinned: isPinned == _sentinel ? this.isPinned : isPinned as bool?,
      isScanned: isScanned == _sentinel ? this.isScanned : isScanned as bool?,
      isLargeFile: isLargeFile == _sentinel
          ? this.isLargeFile
          : isLargeFile as bool?,
      sort: sort ?? this.sort,
    );
  }

  bool get hasActiveFilter =>
      categoryKey != null ||
      fileTypeKey != null ||
      isFavorite != null ||
      isPinned != null ||
      isScanned != null ||
      isLargeFile != null ||
      sort != 'newest';

  static const _sentinel = Object();
}

final documentFilterProvider =
    StateProvider<DocumentFilter>((ref) => const DocumentFilter());

final filteredDocumentsProvider = FutureProvider<List<Document>>((ref) async {
  final filter = ref.watch(documentFilterProvider);
  final repo = ref.watch(documentRepositoryProvider);
  ref.watch(allDocumentsProvider);
  return repo.getFiltered(
    categoryKey: filter.categoryKey,
    fileTypeKey: filter.fileTypeKey,
    isFavorite: filter.isFavorite,
    isPinned: filter.isPinned,
    isScanned: filter.isScanned,
    isLargeFile: filter.isLargeFile,
    sort: filter.sort,
  );
});

final documentByIdProvider =
    FutureProvider.family<Document?, int>((ref, id) async {
  return ref.watch(documentRepositoryProvider).getById(id);
});
