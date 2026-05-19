import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../controllers/support_controller.dart';

class AnnouncementsPage extends GetView<SupportController> {
  const AnnouncementsPage({super.key});

  @override
  Widget build(BuildContext context) {
    controller.loadAnnouncements();

    return Scaffold(
      appBar: AppBar(title: const Text('الإعلانات')),
      body: Obx(() {
        if (controller.isLoading.value) return const Center(child: CircularProgressIndicator());
        if (controller.announcements.isEmpty) {
          return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.announcement_outlined, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text('لا توجد إعلانات', style: TextStyle(fontSize: 18)),
          ]));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.announcements.length,
          itemBuilder: (context, index) {
            final ann = controller.announcements[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: AppTheme.info.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.campaign, color: AppTheme.info)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(ann.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                ]),
                const SizedBox(height: 12),
                Text(ann.content, style: TextStyle(color: Colors.grey.shade700, height: 1.5)),
                const SizedBox(height: 12),
                Text(DateFormat('MMMM dd, yyyy').format(ann.createdAt), style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
              ]),
            );
          },
        );
      }),
    );
  }
}
