import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../controllers/support_controller.dart';

class ChatPage extends GetView<SupportController> {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context) {
    final recipientId = Get.parameters['recipientId'] ?? 'admin';
    controller.loadMessages(recipientId);

    return Scaffold(
      appBar: AppBar(title: const Text('محادثة الدعم')),
      body: Column(
        children: [
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) return const Center(child: CircularProgressIndicator());
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: controller.messages.length,
                itemBuilder: (context, index) {
                  final msg = controller.messages[index];
                  return Align(
                    alignment: msg.isFromMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: msg.isFromMe ? AppTheme.primaryColor : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(msg.content, style: TextStyle(color: msg.isFromMe ? Colors.white : Colors.black87)),
                    ),
                  );
                },
              );
            }),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
            child: Row(
              children: [
                Expanded(child: TextField(controller: controller.messageController, decoration: InputDecoration(hintText: 'اكتب رسالة...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(25))))),
                const SizedBox(width: 12),
                CircleAvatar(backgroundColor: AppTheme.primaryColor, child: IconButton(icon: const Icon(Icons.send, color: Colors.white), onPressed: () => controller.sendMessage(recipientId))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
