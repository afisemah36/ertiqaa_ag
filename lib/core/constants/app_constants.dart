/// Application constants

class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'Irtiqaa';
  static const String appVersion = '1.0.0';

  // API Configuration
  // Production server URL - with /api suffix for all API routes
  static String get baseUrl {
    // Use the remote server for all platforms
    return 'http://infosmile17.com/api';
  }
  static const int connectionTimeout = 30000;
  static const int receiveTimeout = 30000;

  // Storage Keys
  static const String studentIdKey = 'student_id';
  static const String userKey = 'user_data';
  static const String themeKey = 'app_theme';
  static const String languageKey = 'app_language';
  static const String rememberMeKey = 'remember_me';
  static const String rememberedEmailKey = 'remembered_email';
  static const String hasLoggedInBeforeKey = 'has_logged_in_before';

  // Pagination
  static const int defaultPageSize = 10;

  // Animation Durations
  static const int shortAnimationDuration = 200;
  static const int mediumAnimationDuration = 400;
  static const int longAnimationDuration = 600;
}
