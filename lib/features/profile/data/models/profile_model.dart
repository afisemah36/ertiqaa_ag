import '../../domain/entities/profile.dart';

class ProfileModel extends Profile {
  const ProfileModel({
    required super.id,
    required super.email,
    required super.name,
    super.phone,
    super.avatar,
    required super.createdAt,
    super.lastLogin,
    required super.enrolledCount,
    required super.completedCount,
    required super.certificatesCount,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String?,
      avatar: json['avatar'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      lastLogin: json['last_login'] != null ? DateTime.parse(json['last_login'] as String) : null,
      enrolledCount: json['enrolled_count'] as int,
      completedCount: json['completed_count'] as int,
      certificatesCount: json['certificates_count'] as int,
    );
  }
}
