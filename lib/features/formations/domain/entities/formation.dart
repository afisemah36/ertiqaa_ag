import 'package:flutter/foundation.dart';

/// Teacher Entity
@immutable
class Teacher {
  final String id;
  final String name;
  final String? avatar;
  final String? bio;
  final double rating;

  const Teacher({
    required this.id,
    required this.name,
    this.avatar,
    this.bio,
    required this.rating,
  });
}

/// Review Entity
@immutable
class Review {
  final String id;
  final String userName;
  final String? userAvatar;
  final double rating;
  final String comment;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.userName,
    this.userAvatar,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });
}

/// Formation Types - أنواع الدورات
enum FormationType {
  batches,    // دفعة
  sessions,   // دورة
  individuals // فردي
}

/// Formation Entity
@immutable
class Formation {
  final String id;
  final FormationType type;
  final String title;          // formation_name / batch_name / session_name / individual_name
  final String description;
  final String? thumbnail;
  final String category;
  final String? programId;
  final String? programName;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? startRegisterDate;
  final DateTime? endRegisterDate;
  final bool isActive;
  final bool skipAcceptance;
  final int durationHours;
  final double price;
  final double rating;
  final int reviewCount;
  final int studentCount;
  final Teacher teacher;
  final List<String> objectives;
  final int sessionCount;

  const Formation({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    this.thumbnail,
    required this.category,
    this.programId,
    this.programName,
    this.startDate,
    this.endDate,
    this.startRegisterDate,
    this.endRegisterDate,
    this.isActive = true,
    this.skipAcceptance = false,
    required this.durationHours,
    required this.price,
    required this.rating,
    required this.reviewCount,
    required this.studentCount,
    required this.teacher,
    required this.objectives,
    required this.sessionCount,
  });

  /// Get type label in Arabic
  String get typeLabel {
    switch (type) {
      case FormationType.batches:
        return 'دفعة';
      case FormationType.sessions:
        return 'دورة';
      case FormationType.individuals:
        return 'تعلم بنفسك';
    }
  }
}

/// Enrollment Entity
@immutable
class Enrollment {
  final String id;
  final String formationId;
  final String formationTitle;
  final String? formationThumbnail;
  final String? formationType; // 'batches', 'sessions', 'individuals'
  final double progress;
  final DateTime enrolledAt;
  final bool isCompleted;

  const Enrollment({
    required this.id,
    required this.formationId,
    required this.formationTitle,
    this.formationThumbnail,
    this.formationType,
    required this.progress,
    required this.enrolledAt,
    required this.isCompleted,
  });
}
