import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/notification.dart';

class NotificationModel extends AppNotification {
  const NotificationModel({
    required super.id,
    required super.title,
    required super.message,
    required super.type,
    required super.createdAt,
    required super.isRead,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as String,
      title: json['title'] as String,
      message: json['message'] as String? ?? '',
      type: json['type'] as String? ?? 'info',
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : DateTime.now(),
      isRead: json['is_read'] as bool? ?? false,
    );
  }
}

abstract class NotificationRemoteDataSource {
  Future<List<NotificationModel>> getNotifications();
  Future<int> getUnreadCount();
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead();
}

class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  final ApiClient _apiClient;

  NotificationRemoteDataSourceImpl({ApiClient? apiClient}) 
      : _apiClient = apiClient ?? ApiClient();

  @override
  Future<List<NotificationModel>> getNotifications() async {
    final response = await _apiClient.get(ApiEndpoints.notifications);

    final data = response.data;
    if (data['success'] != true) {
      return [];
    }

    return (data['data']['notifications'] as List)
        .map((json) => NotificationModel.fromJson(json))
        .toList();
  }

  @override
  Future<int> getUnreadCount() async {
    final response = await _apiClient.get(ApiEndpoints.unreadCount);
    final data = response.data;
    if (data['success'] != true) {
      return 0;
    }
    return (data['data']['unread_count'] as int?) ?? 0;
  }

  @override
  Future<void> markAsRead(String id) async {
    await _apiClient.post(ApiEndpoints.markNotificationRead(id));
  }

  @override
  Future<void> markAllAsRead() async {
    await _apiClient.post(ApiEndpoints.markAllNotificationsRead);
  }
}
