import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:get/get.dart';
import 'auth_service.dart';
import '../network/api_client.dart';

/// Service for downloading files and showing notifications
class DownloadService {
  static final DownloadService _instance = DownloadService._internal();
  factory DownloadService() => _instance;
  DownloadService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  final Dio _dio = createSecureDio();
  bool _isInitialized = false;

  /// Initialize the notification service
  Future<void> init() async {
    if (_isInitialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    _isInitialized = true;
  }

  /// Handle notification tap - open the file
  void _onNotificationTap(NotificationResponse response) {
    final filePath = response.payload;
    if (filePath != null && filePath.isNotEmpty) {
      OpenFilex.open(filePath);
    }
  }

  /// Get the public Downloads directory
  Future<Directory> _getDownloadsDirectory() async {
    if (Platform.isAndroid) {
      // Try public Downloads folder first
      final publicDir = Directory('/storage/emulated/0/Download');
      if (await publicDir.exists()) {
        return publicDir;
      }

      // Fallback to external storage path
      final extDir = await getExternalStorageDirectory();
      if (extDir != null) {
        String newPath = '';
        final folders = extDir.path.split('/');
        for (int i = 1; i < folders.length; i++) {
          if (folders[i] == 'Android') break;
          newPath += '/${folders[i]}';
        }
        newPath += '/Download';
        final dir = Directory(newPath);
        if (await dir.exists()) {
          return dir;
        }
      }

      // Final fallback
      return await getApplicationDocumentsDirectory();
    } else if (Platform.isIOS) {
      return await getApplicationDocumentsDirectory();
    } else {
      return await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
    }
  }

  /// Download a file and show notification when complete
  Future<String?> downloadFile({
    required String url,
    required String fileName,
    required String fileType,
    Function(double)? onProgress,
    Function(String)? onSuccess,
    Function(String)? onError,
  }) async {
    try {
      await init();

      // Show downloading notification
      await _showDownloadingNotification(fileName);

      // Get downloads directory
      final dir = await _getDownloadsDirectory();
      final savePath = '${dir.path}/$fileName';

      debugPrint('📥 Downloading to: $savePath');

      // Get student ID for auth
      final authService = Get.find<AuthService>(); // Assuming AuthService is injected or singleton
      // Since AuthService is a singleton in previous code: AuthService()
      // Let's check imports. AuthService was imported in ApiClient as `import '../services/auth_service.dart';`
      // In DownloadService imports: 
      // 8: 
      // We need to import AuthService.
      
      // Let's modify the imports first or do it all in one go if I can add imports. 
      // replace_file_content works on a block.
      
      // I'll assume I need to add the import first.
      
      // Wait, looking at AuthService definition:
      // class AuthService {
      //   static final AuthService _instance = AuthService._internal();
      //   factory AuthService() => _instance;
      // ...
      
      // So I can just use `AuthService().studentId`.
      
      final headers = <String, dynamic>{};
      final studentId = AuthService().studentId;
      if (studentId != null && studentId.isNotEmpty) {
        headers['X-Student-ID'] = studentId;
      }

      // Download file
      await _dio.download(
        url,
        savePath,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            final progress = received / total;
            onProgress?.call(progress);
          }
        },
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: true,
          headers: headers,
        ),
      );

      // Verify file exists
      final file = File(savePath);
      if (await file.exists() && await file.length() > 0) {
        debugPrint('📥 Download complete: $savePath');

        // Show success notification with tap to open
        await _showSuccessNotification(fileName, savePath, fileType);

        onSuccess?.call(savePath);
        return savePath;
      } else {
        throw Exception('فشل حفظ الملف');
      }
    } catch (e) {
      debugPrint('📥 Download error: $e');
      
      // Show error notification
      await _showErrorNotification(fileName);

      final errorMsg = _getErrorMessage(e);
      onError?.call(errorMsg);
      return null;
    }
  }

  /// Show downloading in progress notification
  Future<void> _showDownloadingNotification(String fileName) async {
    const androidDetails = AndroidNotificationDetails(
      'download_channel',
      'التحميلات',
      channelDescription: 'إشعارات تحميل الملفات',
      importance: Importance.low,
      priority: Priority.low,
      showProgress: true,
      indeterminate: true,
      ongoing: true,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      fileName.hashCode,
      'جاري التحميل...',
      fileName,
      details,
    );
  }

  /// Show success notification with tap to open
  Future<void> _showSuccessNotification(String fileName, String filePath, String fileType) async {
    const androidDetails = AndroidNotificationDetails(
      'download_channel',
      'التحميلات',
      channelDescription: 'إشعارات تحميل الملفات',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      fileName.hashCode,
      'تم تحميل $fileType بنجاح ✓',
      'اضغط لفتح: $fileName',
      details,
      payload: filePath,
    );
  }

  /// Show error notification
  Future<void> _showErrorNotification(String fileName) async {
    const androidDetails = AndroidNotificationDetails(
      'download_channel',
      'التحميلات',
      channelDescription: 'إشعارات تحميل الملفات',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      fileName.hashCode,
      'فشل التحميل ✗',
      fileName,
      details,
    );
  }

  String _getErrorMessage(dynamic error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'انتهت مهلة الاتصال';
        case DioExceptionType.connectionError:
          return 'لا يوجد اتصال بالإنترنت';
        case DioExceptionType.badResponse:
          return 'الملف غير موجود';
        default:
          return 'خطأ في التحميل';
      }
    }
    return error.toString();
  }

  /// Open a file with external app
  Future<void> openFile(String filePath) async {
    final result = await OpenFilex.open(filePath);
    if (result.type != ResultType.done) {
      Get.snackbar(
        'تنبيه',
        'لا يوجد تطبيق لفتح هذا الملف',
        backgroundColor: Colors.orange.shade100,
        colorText: Colors.orange.shade900,
      );
    }
  }
}
