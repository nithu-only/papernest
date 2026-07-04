import 'package:flutter/material.dart';
import 'package:isar/isar.dart';
import 'package:pocketvault/core/constants/app_constants.dart';
import 'package:uuid/uuid.dart';

part 'document.g.dart';

enum DocumentCategory {
  identity,
  education,
  employment,
  finance,
  medical,
  insurance,
  travel,
  property,
  vehicle,
  certificates,
  personal,
  others;

  String get displayName => CategoryConstants.nameForKey(name);
  IconData get icon => CategoryConstants.iconForKey(name);
  Color get color => CategoryConstants.colorForKey(name);
}

enum DocFileType {
  pdf,
  image,
  unknown;

  String get displayName {
    switch (this) {
      case DocFileType.pdf:
        return 'PDF';
      case DocFileType.image:
        return 'Image';
      case DocFileType.unknown:
        return 'File';
    }
  }

  static DocFileType fromExtension(String ext) {
    switch (ext.toLowerCase()) {
      case '.pdf':
        return DocFileType.pdf;
      case '.jpg':
      case '.jpeg':
      case '.png':
      case '.webp':
      case '.gif':
      case '.bmp':
        return DocFileType.image;
      default:
        return DocFileType.unknown;
    }
  }
}

@collection
class Document {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  String docId = const Uuid().v4();

  @Index(type: IndexType.value)
  late String title;

  @Index(type: IndexType.value)
  String categoryKey = 'others';

  List<String> tags = [];

  String? description;
  String? notes;

  @Index(type: IndexType.value)
  late String filePath;

  late String originalFileName;

  String fileTypeKey = 'unknown';

  int fileSize = 0;

  @Index(type: IndexType.value)
  DateTime dateAdded = DateTime.now();

  DateTime? dateModified;

  @Index(type: IndexType.value)
  bool isFavorite = false;

  @Index(type: IndexType.value)
  bool isPinned = false;

  @Index(type: IndexType.value)
  bool isDeleted = false;

  DateTime? expiryDate;
  int? reminderDays;

  @Index(type: IndexType.value)
  String? ocrText;

  bool ocrProcessed = false;

  int pageCount = 1;

  bool isScanned = false;
  bool isCameraCapture = false;
  bool isGalleryImport = false;

  DateTime? deletedAt;

  // ── Derived helpers (not stored in Isar) ─────────────────────────────────

  @ignore
  DocumentCategory get category => DocumentCategory.values.firstWhere(
        (e) => e.name == categoryKey,
        orElse: () => DocumentCategory.others,
      );

  @ignore
  set category(DocumentCategory value) => categoryKey = value.name;

  @ignore
  DocFileType get fileType => DocFileType.fromExtension(
        originalFileName.contains('.')
            ? '.${originalFileName.split('.').last}'
            : '',
      );

  @ignore
  bool get hasExpiry => expiryDate != null;

  @ignore
  bool get hasReminder => reminderDays != null && hasExpiry;

  @ignore
  bool get isExpired =>
      expiryDate != null && expiryDate!.isBefore(DateTime.now());

  @ignore
  bool get isExpiringSoon {
    if (expiryDate == null) return false;
    final diff = expiryDate!.difference(DateTime.now()).inDays;
    return diff >= 0 && diff <= 30;
  }

  @ignore
  bool get isLargeFile => fileSize >= AppConstants.largFileSizeBytes;

  @ignore
  bool get shouldAutoDelete {
    if (!isDeleted || deletedAt == null) return false;
    return DateTime.now().difference(deletedAt!).inDays >= 30;
  }

  @ignore
  int get trashDaysRemaining {
    if (!isDeleted || deletedAt == null) return 0;
    final deleteOn = deletedAt!.add(const Duration(days: 30));
    return deleteOn.difference(DateTime.now()).inDays.clamp(0, 30);
  }
}
