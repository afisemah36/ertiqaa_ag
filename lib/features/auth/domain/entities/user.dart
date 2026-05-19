import 'package:flutter/foundation.dart';

/// User entity - Domain layer
@immutable
class User {
  final String id;
  final String email;
  final String name;
  final String? phone;
  final String? nationality;
  final String? residenceCountry;
  final String? birthDate;
  final String? avatar;
  final DateTime createdAt;
  final DateTime? lastLogin;

  const User({
    required this.id,
    required this.email,
    required this.name,
    this.phone,
    this.nationality,
    this.residenceCountry,
    this.birthDate,
    this.avatar,
    required this.createdAt,
    this.lastLogin,
  });

  User copyWith({
    String? id,
    String? email,
    String? name,
    String? phone,
    String? nationality,
    String? residenceCountry,
    String? birthDate,
    String? avatar,
    DateTime? createdAt,
    DateTime? lastLogin,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      nationality: nationality ?? this.nationality,
      residenceCountry: residenceCountry ?? this.residenceCountry,
      birthDate: birthDate ?? this.birthDate,
      avatar: avatar ?? this.avatar,
      createdAt: createdAt ?? this.createdAt,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is User && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
