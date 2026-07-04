import 'package:flutter/material.dart';

class AppConstants {
  static const String appName = 'PaperNest';
  static const String packageName = 'com.papernest.pocketvault';
  static const String version = '1.0.0';
  static const int trashRetentionDays = 30;
  static const int maxPinLength = 6;
  static const int minPinLength = 4;

  // Shared prefs keys
  static const String keyThemeMode = 'theme_mode';
  static const String keyNotificationsEnabled = 'notifications_enabled';
  static const String keyHideAppPreview = 'hide_app_preview';
  static const String keyFirstLaunch = 'first_launch';

  // Storage folders
  static const String documentsFolder = 'documents';
  static const String thumbnailsFolder = 'thumbnails';
  static const String backupsFolder = 'backups';

  // File size limits
  static const int largFileSizeBytes = 10 * 1024 * 1024; // 10 MB
}

class CategoryConstants {
  static const List<Map<String, dynamic>> categories = [
    {
      'key': 'identity',
      'name': 'Identity',
      'icon': Icons.badge_outlined,
      'color': Color(0xFF4285F4),
    },
    {
      'key': 'education',
      'name': 'Education',
      'icon': Icons.school_outlined,
      'color': Color(0xFF0F9D58),
    },
    {
      'key': 'employment',
      'name': 'Employment',
      'icon': Icons.work_outline,
      'color': Color(0xFF673AB7),
    },
    {
      'key': 'finance',
      'name': 'Finance',
      'icon': Icons.account_balance_outlined,
      'color': Color(0xFF0097A7),
    },
    {
      'key': 'medical',
      'name': 'Medical',
      'icon': Icons.medical_services_outlined,
      'color': Color(0xFFE53935),
    },
    {
      'key': 'insurance',
      'name': 'Insurance',
      'icon': Icons.security_outlined,
      'color': Color(0xFF1E88E5),
    },
    {
      'key': 'travel',
      'name': 'Travel',
      'icon': Icons.flight_outlined,
      'color': Color(0xFFFF6F00),
    },
    {
      'key': 'property',
      'name': 'Property',
      'icon': Icons.home_outlined,
      'color': Color(0xFF558B2F),
    },
    {
      'key': 'vehicle',
      'name': 'Vehicle',
      'icon': Icons.directions_car_outlined,
      'color': Color(0xFF00695C),
    },
    {
      'key': 'certificates',
      'name': 'Certificates',
      'icon': Icons.workspace_premium_outlined,
      'color': Color(0xFFF4511E),
    },
    {
      'key': 'personal',
      'name': 'Personal',
      'icon': Icons.person_outline,
      'color': Color(0xFF8E24AA),
    },
    {
      'key': 'others',
      'name': 'Others',
      'icon': Icons.folder_outlined,
      'color': Color(0xFF546E7A),
    },
  ];

  static IconData iconForKey(String key) {
    final match = categories.firstWhere(
      (c) => c['key'] == key,
      orElse: () => categories.last,
    );
    return match['icon'] as IconData;
  }

  static Color colorForKey(String key) {
    final match = categories.firstWhere(
      (c) => c['key'] == key,
      orElse: () => categories.last,
    );
    return match['color'] as Color;
  }

  static String nameForKey(String key) {
    final match = categories.firstWhere(
      (c) => c['key'] == key,
      orElse: () => categories.last,
    );
    return match['name'] as String;
  }
}
