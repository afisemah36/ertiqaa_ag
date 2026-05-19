import 'package:get/get.dart';
import '../../domain/entities/notification.dart';
import '../../domain/repositories/notification_repository.dart';

class NotificationsController extends GetxController {
  final NotificationRepository repository;
  NotificationsController({required this.repository});

  final RxList<AppNotification> notifications = <AppNotification>[].obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    isLoading.value = true;
    final result = await repository.getNotifications();
    result.fold((f) => null, (data) => notifications.value = data);
    isLoading.value = false;
  }

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  Future<void> markAsRead(String id) async {
    await repository.markAsRead(id);
    await loadNotifications();
  }

  Future<void> markAllAsRead() async {
    await repository.markAllAsRead();
    await loadNotifications();
  }
}
