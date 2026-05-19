import 'package:flutter/foundation.dart';

/// Profile Entity
@immutable
class Profile {
  final String id;
  final String email;
  final String name;
  final String? phone;
  final String? avatar;
  final DateTime createdAt;
  final DateTime? lastLogin;
  final int enrolledCount;
  final int completedCount;
  final int certificatesCount;

  const Profile({
    required this.id,
    required this.email,
    required this.name,
    this.phone,
    this.avatar,
    required this.createdAt,
    this.lastLogin,
    required this.enrolledCount,
    required this.completedCount,
    required this.certificatesCount,
  });
}
