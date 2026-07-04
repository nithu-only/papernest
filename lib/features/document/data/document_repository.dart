import 'dart:io';
import 'package:isar/isar.dart';
import 'package:path/path.dart' as p;
import 'package:pocketvault/core/constants/app_constants.dart';
import 'package:pocketvault/core/utils/file_utils.dart';
import 'package:pocketvault/features/document/data/document.dart';
import 'package:uuid/uuid.dart';

class DocumentRepository {
  final Isar _isar;
  DocumentRepository(this._isar);

  // ── Queries ──────────────────────────────────────────────────────────────

  Stream<List<Document>> watchAll() {
    return _isar.documents
        .filter()
        .isDeletedEqualTo(false)
        .sortByDateAddedDesc()
        .watch(fireImmediately: true);
  }

  Stream<List<Document>> watchCategory(String categoryKey) {
    return _isar.documents
        .filter()
        .isDeletedEqualTo(false)
        .categoryKeyEqualTo(categoryKey)
        .sortByDateAddedDesc()
        .watch(fireImmediately: true);
  }

  Stream<List<Document>> watchFavorites() {
    return _isar.documents
        .filter()
        .isDeletedEqualTo(false)
        .isFavoriteEqualTo(true)
        .sortByDateAddedDesc()
        .watch(fireImmediately: true);
  }

  Stream<List<Document>> watchPinned() {
    return _isar.documents
        .filter()
        .isDeletedEqualTo(false)
        .isPinnedEqualTo(true)
        .sortByDateAddedDesc()
        .watch(fireImmediately: true);
  }

  Stream<List<Document>> watchRecent({int limit = 10}) {
    return _isar.documents
        .filter()
        .isDeletedEqualTo(false)
        .sortByDateAddedDesc()
        .limit(limit)
        .watch(fireImmediately: true);
  }

  Stream<List<Document>> watchTrash() {
    return _isar.documents
        .filter()
        .isDeletedEqualTo(true)
        .sortByDeletedAtDesc()
        .watch(fireImmediately: true);
  }

  Future<Document?> getById(int id) async {
    return _isar.documents.get(id);
  }

  Future<Document?> getByDocId(String docId) async {
    return _isar.documents.filter().docIdEqualTo(docId).findFirst();
  }

  Future<List<Document>> search(String query) async {
    if (query.trim().isEmpty) return [];
    final q = query.toLowerCase();
    return _isar.documents
        .filter()
        .isDeletedEqualTo(false)
        .group((g) => g
            .titleContains(q, caseSensitive: false)
            .or()
            .ocrTextContains(q, caseSensitive: false)
            .or()
            .descriptionContains(q, caseSensitive: false)
            .or()
            .notesContains(q, caseSensitive: false)
            .or()
            .categoryKeyContains(q, caseSensitive: false))
        .sortByDateAddedDesc()
        .findAll();
  }

  Future<List<Document>> getFiltered({
    String? categoryKey,
    String? fileTypeKey,
    bool? isFavorite,
    bool? isPinned,
    bool? isScanned,
    bool? isLargeFile,
    String sort = 'newest',
  }) async {
    var query = _isar.documents.filter().isDeletedEqualTo(false);

    if (categoryKey != null) {
      query = query.categoryKeyEqualTo(categoryKey);
    }
    if (fileTypeKey != null) {
      query = query.fileTypeKeyEqualTo(fileTypeKey);
    }
    if (isFavorite != null) {
      query = query.isFavoriteEqualTo(isFavorite);
    }
    if (isPinned != null) {
      query = query.isPinnedEqualTo(isPinned);
    }
    if (isScanned != null) {
      query = query.isScannedEqualTo(isScanned);
    }

    List<Document> results = await query.findAll();

    if (isLargeFile == true) {
      results = results
          .where((d) => d.fileSize >= AppConstants.largFileSizeBytes)
          .toList();
    } else if (isLargeFile == false) {
      results = results
          .where((d) => d.fileSize < AppConstants.largFileSizeBytes)
          .toList();
    }

    switch (sort) {
      case 'oldest':
        results.sort((a, b) => a.dateAdded.compareTo(b.dateAdded));
        break;
      case 'name_asc':
        results.sort((a, b) =>
            a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case 'name_desc':
        results.sort((a, b) =>
            b.title.toLowerCase().compareTo(a.title.toLowerCase()));
        break;
      case 'size_asc':
        results.sort((a, b) => a.fileSize.compareTo(b.fileSize));
        break;
      case 'size_desc':
        results.sort((a, b) => b.fileSize.compareTo(a.fileSize));
        break;
      default: // newest
        results.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    }

    return results;
  }

  Future<Map<String, int>> getCategoryStats() async {
    final docs = await _isar.documents
        .filter()
        .isDeletedEqualTo(false)
        .findAll();
    final Map<String, int> stats = {};
    for (final doc in docs) {
      stats[doc.categoryKey] = (stats[doc.categoryKey] ?? 0) + 1;
    }
    return stats;
  }

  Future<int> getTotalCount() async {
    return _isar.documents.filter().isDeletedEqualTo(false).count();
  }

  Future<int> getTotalSize() async {
    final docs = await _isar.documents
        .filter()
        .isDeletedEqualTo(false)
        .findAll();
    return docs.fold<int>(0, (sum, d) => sum + d.fileSize);
  }

  // ── Write ─────────────────────────────────────────────────────────────────

  Future<Document> addDocument({
    required String title,
    required String sourcePath,
    required DocumentCategory category,
    List<String> tags = const [],
    String? description,
    String? notes,
    DateTime? expiryDate,
    int? reminderDays,
    bool isScanned = false,
    bool isCameraCapture = false,
    bool isGalleryImport = false,
  }) async {
    final file = File(sourcePath);
    final ext = p.extension(sourcePath);
    final docId = const Uuid().v4();
    final fileName = '$docId$ext';

    final copied = await FileUtils.copyToDocumentsDir(
      sourcePath,
      customName: fileName,
    );
    if (copied == null) throw Exception('Failed to copy file');

    final doc = Document()
      ..docId = docId
      ..title = title
      ..categoryKey = category.name
      ..tags = tags
      ..description = description
      ..notes = notes
      ..filePath = copied.path
      ..originalFileName = p.basename(sourcePath)
      ..fileTypeKey = DocFileType.fromExtension(ext).name
      ..fileSize = copied.lengthSync()
      ..dateAdded = DateTime.now()
      ..expiryDate = expiryDate
      ..reminderDays = reminderDays
      ..isScanned = isScanned
      ..isCameraCapture = isCameraCapture
      ..isGalleryImport = isGalleryImport;

    await _isar.writeTxn(() => _isar.documents.put(doc));
    return doc;
  }

  Future<void> updateDocument(Document doc) async {
    doc.dateModified = DateTime.now();
    await _isar.writeTxn(() => _isar.documents.put(doc));
  }

  Future<void> toggleFavorite(int id) async {
    final doc = await _isar.documents.get(id);
    if (doc == null) return;
    await _isar.writeTxn(() async {
      doc.isFavorite = !doc.isFavorite;
      doc.dateModified = DateTime.now();
      await _isar.documents.put(doc);
    });
  }

  Future<void> togglePinned(int id) async {
    final doc = await _isar.documents.get(id);
    if (doc == null) return;
    await _isar.writeTxn(() async {
      doc.isPinned = !doc.isPinned;
      doc.dateModified = DateTime.now();
      await _isar.documents.put(doc);
    });
  }

  Future<void> moveToTrash(int id) async {
    final doc = await _isar.documents.get(id);
    if (doc == null) return;
    await _isar.writeTxn(() async {
      doc.isDeleted = true;
      doc.deletedAt = DateTime.now();
      doc.isPinned = false;
      await _isar.documents.put(doc);
    });
  }

  Future<void> restoreFromTrash(int id) async {
    final doc = await _isar.documents.get(id);
    if (doc == null) return;
    await _isar.writeTxn(() async {
      doc.isDeleted = false;
      doc.deletedAt = null;
      await _isar.documents.put(doc);
    });
  }

  Future<void> permanentlyDelete(int id) async {
    final doc = await _isar.documents.get(id);
    if (doc != null) {
      await FileUtils.deleteFile(doc.filePath);
    }
    await _isar.writeTxn(() => _isar.documents.delete(id));
  }

  Future<void> emptyTrash() async {
    final trashed = await _isar.documents
        .filter()
        .isDeletedEqualTo(true)
        .findAll();
    for (final doc in trashed) {
      await FileUtils.deleteFile(doc.filePath);
    }
    await _isar.writeTxn(() async {
      final ids = trashed.map((d) => d.id).toList();
      await _isar.documents.deleteAll(ids);
    });
  }

  Future<void> purgeExpiredTrash() async {
    final trashed = await _isar.documents
        .filter()
        .isDeletedEqualTo(true)
        .findAll();
    final expired = trashed.where((d) => d.shouldAutoDelete).toList();
    for (final doc in expired) {
      await FileUtils.deleteFile(doc.filePath);
    }
    await _isar.writeTxn(() async {
      final ids = expired.map((d) => d.id).toList();
      await _isar.documents.deleteAll(ids);
    });
  }

  Future<void> updateOcrText(int id, String text) async {
    final doc = await _isar.documents.get(id);
    if (doc == null) return;
    await _isar.writeTxn(() async {
      doc.ocrText = text;
      doc.ocrProcessed = true;
      await _isar.documents.put(doc);
    });
  }

  Future<List<Document>> getAllForBackup() async {
    return _isar.documents.where().findAll();
  }
}

