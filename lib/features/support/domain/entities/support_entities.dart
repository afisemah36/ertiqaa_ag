import 'package:flutter/foundation.dart';

@immutable
class Message {
  final String id;
  final String senderId;
  final String receiverId;
  final String content;
  final DateTime sentAt;
  final bool isFromMe;

  const Message({required this.id, required this.senderId, required this.receiverId, required this.content, required this.sentAt, required this.isFromMe});
}

@immutable
class Announcement {
  final String id;
  final String title;
  final String content;
  final DateTime createdAt;

  const Announcement({required this.id, required this.title, required this.content, required this.createdAt});
}
