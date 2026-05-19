import 'package:flutter/foundation.dart';

/// App Settings Entity
@immutable
class AppSettings {
  final String language; // 'ar' or 'en'
  final bool isDarkMode;
  final bool notificationsEnabled;

  const AppSettings({
    this.language = 'ar',
    this.isDarkMode = false,
    this.notificationsEnabled = true,
  });

  AppSettings copyWith({
    String? language,
    bool? isDarkMode,
    bool? notificationsEnabled,
  }) {
    return AppSettings(
      language: language ?? this.language,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    );
  }
}
