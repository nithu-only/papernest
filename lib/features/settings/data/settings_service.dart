import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketvault/core/constants/app_constants.dart';
import 'package:pocketvault/core/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

final settingsServiceProvider = Provider<SettingsService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SettingsService(prefs);
});

final themeModeProvider = StateProvider<AppThemeMode>((ref) {
  final service = ref.watch(settingsServiceProvider);
  return service.getThemeMode();
});

final notificationsEnabledProvider = StateProvider<bool>((ref) {
  final service = ref.watch(settingsServiceProvider);
  return service.getNotificationsEnabled();
});

final hideAppPreviewProvider = StateProvider<bool>((ref) {
  final service = ref.watch(settingsServiceProvider);
  return service.getHideAppPreview();
});

class SettingsService {
  final SharedPreferences _prefs;
  SettingsService(this._prefs);

  AppThemeMode getThemeMode() {
    final val = _prefs.getString(AppConstants.keyThemeMode);
    return AppThemeMode.values.firstWhere(
      (m) => m.name == val,
      orElse: () => AppThemeMode.system,
    );
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    await _prefs.setString(AppConstants.keyThemeMode, mode.name);
  }

  bool getNotificationsEnabled() {
    return _prefs.getBool(AppConstants.keyNotificationsEnabled) ?? true;
  }

  Future<void> setNotificationsEnabled(bool value) async {
    await _prefs.setBool(AppConstants.keyNotificationsEnabled, value);
  }

  bool getHideAppPreview() {
    return _prefs.getBool(AppConstants.keyHideAppPreview) ?? true;
  }

  Future<void> setHideAppPreview(bool value) async {
    await _prefs.setBool(AppConstants.keyHideAppPreview, value);
  }

  bool getFirstLaunch() {
    return _prefs.getBool(AppConstants.keyFirstLaunch) ?? true;
  }

  Future<void> setFirstLaunchDone() async {
    await _prefs.setBool(AppConstants.keyFirstLaunch, false);
  }
}

// Flutter ThemeMode mapping
extension AppThemeModeToFlutter on AppThemeMode {
  ThemeMode get flutterThemeMode {
    switch (this) {
      case AppThemeMode.system:
        return ThemeMode.system;
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
    }
  }
}
