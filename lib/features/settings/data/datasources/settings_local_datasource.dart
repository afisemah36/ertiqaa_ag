import 'package:get_storage/get_storage.dart';
import '../../domain/entities/app_settings.dart';

abstract class SettingsLocalDataSource {
  AppSettings getSettings();
  Future<void> saveSettings(AppSettings settings);
  Future<void> setLanguage(String language);
  Future<void> setDarkMode(bool isDarkMode);
  Future<void> setNotifications(bool enabled);
  Future<void> clearAll();
}

class SettingsLocalDataSourceImpl implements SettingsLocalDataSource {
  final GetStorage storage;

  static const _keyLanguage = 'language';
  static const _keyDarkMode = 'dark_mode';
  static const _keyNotifications = 'notifications_enabled';

  SettingsLocalDataSourceImpl(this.storage);

  @override
  AppSettings getSettings() {
    return AppSettings(
      language: storage.read(_keyLanguage) ?? 'ar',
      isDarkMode: storage.read(_keyDarkMode) ?? false,
      notificationsEnabled: storage.read(_keyNotifications) ?? true,
    );
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    await storage.write(_keyLanguage, settings.language);
    await storage.write(_keyDarkMode, settings.isDarkMode);
    await storage.write(_keyNotifications, settings.notificationsEnabled);
  }

  @override
  Future<void> setLanguage(String language) async {
    await storage.write(_keyLanguage, language);
  }

  @override
  Future<void> setDarkMode(bool isDarkMode) async {
    await storage.write(_keyDarkMode, isDarkMode);
  }

  @override
  Future<void> setNotifications(bool enabled) async {
    await storage.write(_keyNotifications, enabled);
  }

  @override
  Future<void> clearAll() async {
    await storage.erase();
  }
}
