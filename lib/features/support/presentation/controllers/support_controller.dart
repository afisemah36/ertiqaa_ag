import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../domain/entities/support_entities.dart';
import '../../domain/repositories/support_repository.dart';

class SupportController extends GetxController {
  final SupportRepository repository;
  SupportController({required this.repository});

  final RxList<Message> messages = <Message>[].obs;
  final RxList<Announcement> announcements = <Announcement>[].obs;
  final RxBool isLoading = false.obs;
  final messageController = TextEditingController();

  Future<void> loadMessages(String recipientId) async {
    isLoading.value = true;
    final result = await repository.getMessages(recipientId);
    result.fold((f) => null, (data) => messages.value = data);
    isLoading.value = false;
  }

  Future<void> sendMessage(String recipientId) async {
    if (messageController.text.isEmpty) return;
    await repository.sendMessage(recipientId, messageController.text);
    messageController.clear();
    await loadMessages(recipientId);
  }

  Future<void> loadAnnouncements() async {
    isLoading.value = true;
    final result = await repository.getAnnouncements();
    result.fold((f) => null, (data) => announcements.value = data);
    isLoading.value = false;
  }

  @override
  void onClose() {
    messageController.dispose();
    super.onClose();
  }
}
