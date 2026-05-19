import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class SettingsController extends GetxController {
  final SettingsRepository repository;

  SettingsController({required this.repository});

  final Rx<AppSettings> settings = const AppSettings().obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadSettings();
  }

  Future<void> loadSettings() async {
    final result = await repository.getSettings();
    result.fold(
      (f) => null,
      (data) => settings.value = data,
    );
  }

  Future<void> toggleDarkMode(bool value) async {
    settings.value = settings.value.copyWith(isDarkMode: value);
    await repository.setDarkMode(value);
    
    Get.changeThemeMode(value ? ThemeMode.dark : ThemeMode.light);
  }

  Future<void> toggleNotifications(bool value) async {
    settings.value = settings.value.copyWith(notificationsEnabled: value);
    await repository.setNotifications(value);
  }

  Future<void> setLanguage(String language) async {
    settings.value = settings.value.copyWith(language: language);
    await repository.setLanguage(language);
    
    Get.updateLocale(Locale(language));
  }

  Future<void> deleteAccount() async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('حذف الحساب؟'),
        content: const Text(
          'هذا الإجراء لا يمكن التراجع عنه. سيتم حذف جميع بياناتك.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('حذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      isLoading.value = true;
      final result = await repository.deleteAccount();
      result.fold(
        (f) => Get.snackbar('خطأ', f.message),
        (_) {
          Get.find<AuthController>().logout();
          Get.snackbar(
            'تم حذف الحساب',
            'تم حذف حسابك بنجاح',
            backgroundColor: Colors.green.shade100,
          );
        },
      );
      isLoading.value = false;
    }
  }

  void showAbout() {
    Get.dialog(
      AlertDialog(
        title: const Text('ارتقاء'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الإصدار: 1.0.0'),
            SizedBox(height: 8),
            Text('تطبيق للتكوين عن بعد'),
            SizedBox(height: 16),
            Text('© 2024 ارتقاء. جميع الحقوق محفوظة.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }
}
