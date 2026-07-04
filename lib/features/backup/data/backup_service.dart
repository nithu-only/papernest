import 'dart:io';
import 'dart:convert';
import 'package:archive/archive_io.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pocketvault/core/utils/file_utils.dart';
import 'package:pocketvault/features/document/data/document.dart';
import 'package:pocketvault/features/document/data/document_repository.dart';
import 'package:pocketvault/features/document/providers/document_providers.dart';

final backupServiceProvider = Provider<BackupService>((ref) {
  final repo = ref.watch(documentRepositoryProvider);
  return BackupService(repo);
});

class BackupInfo {
  final String path;
  final String name;
  final int size;
  final DateTime created;

  BackupInfo({
    required this.path,
    required this.name,
    required this.size,
    required this.created,
  });
}

class BackupService {
  final DocumentRepository _repo;
  BackupService(this._repo);

  Future<String> createBackup() async {
    final backupsDir = await FileUtils.getBackupsDir();
    final docsDir = await FileUtils.getDocumentsDir();

    final timestamp =
        DateTime.now().toString().replaceAll(RegExp(r'[:\s.]'), '-');
    final zipName = 'papernest-backup-$timestamp.zip';
    final zipPath = p.join(backupsDir.path, zipName);

    // Get all documents metadata
    final docs = await _repo.getAllForBackup();
    final metaJson = jsonEncode(docs.map((d) => {
          'docId': d.docId,
          'title': d.title,
          'categoryKey': d.categoryKey,
          'tags': d.tags,
          'description': d.description,
          'notes': d.notes,
          'originalFileName': d.originalFileName,
          'fileTypeKey': d.fileTypeKey,
          'fileSize': d.fileSize,
          'dateAdded': d.dateAdded.toIso8601String(),
          'dateModified': d.dateModified?.toIso8601String(),
          'isFavorite': d.isFavorite,
          'isPinned': d.isPinned,
          'isDeleted': d.isDeleted,
          'expiryDate': d.expiryDate?.toIso8601String(),
          'reminderDays': d.reminderDays,
          'ocrText': d.ocrText,
          'ocrProcessed': d.ocrProcessed,
          'pageCount': d.pageCount,
          'isScanned': d.isScanned,
          'isCameraCapture': d.isCameraCapture,
          'isGalleryImport': d.isGalleryImport,
          'deletedAt': d.deletedAt?.toIso8601String(),
          'filePath': d.filePath,
        }).toList());

    final archive = Archive();

    // Add metadata
    archive.addFile(ArchiveFile(
      'metadata.json',
      metaJson.length,
      utf8.encode(metaJson),
    ));

    // Add document files
    for (final doc in docs) {
      final file = File(doc.filePath);
      if (file.existsSync()) {
        final bytes = file.readAsBytesSync();
        archive.addFile(ArchiveFile(
          'documents/${p.basename(doc.filePath)}',
          bytes.length,
          bytes,
        ));
      }
    }

    // Write zip
    final encoder = ZipEncoder();
    final zipBytes = encoder.encode(archive);
    if (zipBytes != null) {
      File(zipPath).writeAsBytesSync(zipBytes);
    }

    return zipPath;
  }

  Future<List<BackupInfo>> getBackupFiles() async {
    final dir = await FileUtils.getBackupsDir();
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.zip'))
        .toList();

    files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));

    return files.map((f) {
      final stat = f.statSync();
      return BackupInfo(
        path: f.path,
        name: p.basename(f.path),
        size: stat.size,
        created: stat.modified,
      );
    }).toList();
  }

  Future<void> deleteBackup(String path) async {
    final file = File(path);
    if (file.existsSync()) file.deleteSync();
  }

  Future<void> restoreBackup(String zipPath) async {
    final bytes = File(zipPath).readAsBytesSync();
    final archive = ZipDecoder().decodeBytes(bytes);

    // Extract files
    final docsDir = await FileUtils.getDocumentsDir();
    for (final file in archive) {
      if (file.name.startsWith('documents/') && file.isFile) {
        final outPath = p.join(docsDir.path, p.basename(file.name));
        final outFile = File(outPath);
        outFile.writeAsBytesSync(file.content as List<int>);
      }
    }

    // Restore metadata
    final metaFile = archive.findFile('metadata.json');
    if (metaFile == null) throw Exception('Invalid backup: missing metadata');

    final metaJson = utf8.decode(metaFile.content as List<int>);
    final metaList = jsonDecode(metaJson) as List;

    // Note: full restore would require writing back to Isar
    // This is a simplified version that just restores files
  }
}
