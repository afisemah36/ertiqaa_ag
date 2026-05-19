import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/routes/app_routes.dart';
import '../controllers/notifications_controller.dart';

class NotificationsPage extends GetView<NotificationsController> {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات'),
        actions: [
          TextButton(onPressed: controller.markAllAsRead, child: const Text('تحديد الكل مقروء')),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) return const Center(child: CircularProgressIndicator());
        if (controller.notifications.isEmpty) {
          return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.notifications_none, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text('لا توجد إشعارات', style: TextStyle(fontSize: 18)),
          ]));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.notifications.length,
          itemBuilder: (context, index) {
            final notif = controller.notifications[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: notif.isRead ? Colors.white : AppTheme.primaryColor.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: notif.isRead ? null : Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
              ),
              child: ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: _getColor(notif.type).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                  child: Icon(_getIcon(notif.type), color: _getColor(notif.type)),
                ),
                title: Text(notif.title, style: TextStyle(fontWeight: notif.isRead ? FontWeight.normal : FontWeight.bold)),
                subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(notif.message, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(DateFormat('d MMM, HH:mm', 'ar').format(notif.createdAt), style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                ]),
                isThreeLine: true,
                onTap: () {
                  controller.markAsRead(notif.id);
                  Get.toNamed(AppRoutes.notificationDetail, arguments: notif);
                },
              ),
            );
          },
        );
      }),
    );
  }

  IconData _getIcon(String type) {
    switch (type) {
      case 'session':
      case 'info':           return Icons.play_circle_outline;
      case 'exam':
      case 'warning':        return Icons.quiz_outlined;
      case 'enrollment':     return Icons.school_outlined;
      case 'certificate':    return Icons.workspace_premium_outlined;
      case 'today_lesson':   return Icons.today;
      case 'delayed':        return Icons.warning_amber_rounded;
      case 'homework':       return Icons.assignment_late_outlined;
      default:               return Icons.notifications_outlined;
    }
  }

  Color _getColor(String type) {
    switch (type) {
      case 'session':
      case 'info':
      case 'today_lesson':   return AppTheme.primaryColor;
      case 'exam':
      case 'warning':        return AppTheme.warning;
      case 'delayed':
      case 'homework':       return Colors.red.shade600;
      case 'enrollment':     return AppTheme.success;
      case 'certificate':    return Colors.amber;
      default:               return AppTheme.primaryColor;
    }
  }
}
