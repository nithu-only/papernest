import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pocketvault/core/constants/app_constants.dart';

class FileUtils {
  static Future<Directory> getDocumentsDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, AppConstants.documentsFolder));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  static Future<Directory> getThumbnailsDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, AppConstants.thumbnailsFolder));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  static Future<Directory> getBackupsDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, AppConstants.backupsFolder));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  static Future<String> getDocumentFilePath(String fileName) async {
    final dir = await getDocumentsDir();
    return p.join(dir.path, fileName);
  }

  static Future<int> getTotalStorageUsed() async {
    final base = await getApplicationDocumentsDirectory();
    return _dirSize(base);
  }

  static int _dirSize(Directory dir) {
    int total = 0;
    try {
      for (final entity in dir.listSync(recursive: true)) {
        if (entity is File) {
          total += entity.lengthSync();
        }
      }
    } catch (_) {}
    return total;
  }

  static String extensionFromPath(String filePath) {
    return p.extension(filePath).toLowerCase();
  }

  static bool isImage(String filePath) {
    final ext = extensionFromPath(filePath);
    return ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp']
        .contains(ext);
  }

  static bool isPdf(String filePath) {
    return extensionFromPath(filePath) == '.pdf';
  }

  static Future<File?> copyToDocumentsDir(String sourcePath,
      {String? customName}) async {
    final source = File(sourcePath);
    if (!source.existsSync()) return null;

    final dir = await getDocumentsDir();
    final ext = p.extension(sourcePath);
    final name = customName ?? '${DateTime.now().millisecondsSinceEpoch}$ext';
    final dest = File(p.join(dir.path, name));
    return source.copy(dest.path);
  }

  static Future<bool> deleteFile(String filePath) async {
    try {
      final file = File(filePath);
      if (file.existsSync()) {
        file.deleteSync();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
