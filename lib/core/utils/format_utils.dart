import 'package:intl/intl.dart';

class FormatUtils {
  static final DateFormat _dateFormat = DateFormat('MMM d, yyyy');
  static final DateFormat _dateTimeFormat = DateFormat('MMM d, yyyy · h:mm a');
  static final DateFormat _timeFormat = DateFormat('h:mm a');
  static final DateFormat _shortDate = DateFormat('d MMM');

  static String formatDate(DateTime date) => _dateFormat.format(date);
  static String formatDateTime(DateTime date) => _dateTimeFormat.format(date);
  static String formatTime(DateTime date) => _timeFormat.format(date);
  static String formatShortDate(DateTime date) => _shortDate.format(date);

  static String formatRelativeDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0) {
      if (diff.inHours == 0) {
        if (diff.inMinutes < 1) return 'Just now';
        return '${diff.inMinutes}m ago';
      }
      return '${diff.inHours}h ago';
    }
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}w ago';
    return formatDate(date);
  }

  static String formatFileSize(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB'];
    int i = 0;
    double size = bytes.toDouble();
    while (size >= 1024 && i < units.length - 1) {
      size /= 1024;
      i++;
    }
    if (i == 0) return '${size.toStringAsFixed(0)} ${units[i]}';
    return '${size.toStringAsFixed(size < 10 ? 1 : 0)} ${units[i]}';
  }

  static String formatExpiryCountdown(DateTime expiry) {
    final now = DateTime.now();
    final diff = expiry.difference(now);
    if (diff.isNegative) return 'Expired';
    if (diff.inDays == 0) return 'Expires today';
    if (diff.inDays == 1) return 'Expires tomorrow';
    if (diff.inDays < 30) return 'Expires in ${diff.inDays} days';
    if (diff.inDays < 365) {
      final months = (diff.inDays / 30).floor();
      return 'Expires in $months ${months == 1 ? 'month' : 'months'}';
    }
    final years = (diff.inDays / 365).floor();
    return 'Expires in $years ${years == 1 ? 'year' : 'years'}';
  }

  static String formatDaysLeft(DateTime expiry) {
    final diff = expiry.difference(DateTime.now()).inDays;
    if (diff < 0) return 'Expired';
    if (diff == 0) return 'Today';
    return '$diff days left';
  }

  static String formatTrashDeletion(DateTime deletedAt) {
    final deleteDate =
        deletedAt.add(const Duration(days: 30));
    final diff = deleteDate.difference(DateTime.now()).inDays;
    if (diff <= 0) return 'Deletes soon';
    if (diff == 1) return 'Deletes tomorrow';
    return 'Deletes in $diff days';
  }
}
