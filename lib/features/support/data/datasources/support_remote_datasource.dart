import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/support_entities.dart';

class MessageModel extends Message {
  const MessageModel({
    required super.id,
    required super.senderId,
    required super.receiverId,
    required super.content,
    required super.sentAt,
    required super.isFromMe,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ?? '',
      receiverId: json['receiver_id']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      sentAt: json['sent_at'] != null
          ? DateTime.tryParse(json['sent_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      isFromMe: json['is_from_me'] as bool? ?? false,
    );
  }
}

class AnnouncementModel extends Announcement {
  const AnnouncementModel({
    required super.id,
    required super.title,
    required super.content,
    required super.createdAt,
  });

  factory AnnouncementModel.fromJson(Map<String, dynamic> json) {
    return AnnouncementModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

abstract class SupportRemoteDataSource {
  Future<List<MessageModel>> getMessages(String recipientId);
  Future<void> sendMessage(String recipientId, String content);
  Future<List<AnnouncementModel>> getAnnouncements();
}

class SupportRemoteDataSourceImpl implements SupportRemoteDataSource {
  final ApiClient _apiClient;

  SupportRemoteDataSourceImpl({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  @override
  Future<List<MessageModel>> getMessages(String recipientId) async {
    final response = await _apiClient.get(ApiEndpoints.supportMessages);

    final data = response.data;
    if (data['success'] != true) {
      return [];
    }

    final dataMap = data['data'] as Map<String, dynamic>?;
    if (dataMap == null) return [];
    
    final messages = dataMap['messages'] as List?;
    if (messages == null) return [];

    return messages
        .where((json) => json != null && json is Map<String, dynamic>)
        .map((json) => MessageModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> sendMessage(String recipientId, String content) async {
    final response = await _apiClient.post(
      ApiEndpoints.sendSupportMessage,
      data: {
        'receiver_id': recipientId,
        'content': content,
      },
    );

    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to send message');
    }
  }

  @override
  Future<List<AnnouncementModel>> getAnnouncements() async {
    final response = await _apiClient.get(ApiEndpoints.announcements);

    final data = response.data;
    if (data['success'] != true) {
      return [];
    }

    final dataMap = data['data'] as Map<String, dynamic>?;
    if (dataMap == null) return [];
    
    final announcements = dataMap['announcements'] as List?;
    if (announcements == null) return [];

    return announcements
        .where((json) => json != null && json is Map<String, dynamic>)
        .map((json) => AnnouncementModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}
