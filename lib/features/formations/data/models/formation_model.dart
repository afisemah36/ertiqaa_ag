import '../../domain/entities/formation.dart';

/// Teacher Model
class TeacherModel extends Teacher {
  const TeacherModel({
    required super.id,
    required super.name,
    super.avatar,
    super.bio,
    required super.rating,
  });

  factory TeacherModel.fromJson(Map<String, dynamic> json) {
    return TeacherModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      avatar: json['avatar'] as String?,
      bio: json['bio'] as String?,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Review Model
class ReviewModel extends Review {
  const ReviewModel({
    required super.id,
    required super.userName,
    super.userAvatar,
    required super.rating,
    required super.comment,
    required super.createdAt,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: json['id']?.toString() ?? '',
      userName: json['user_name']?.toString() ?? '',
      userAvatar: json['user_avatar'] as String?,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      comment: json['comment']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

/// Formation Model
class FormationModel extends Formation {
  const FormationModel({
    required super.id,
    required super.type,
    required super.title,
    required super.description,
    super.thumbnail,
    required super.category,
    super.programId,
    super.programName,
    super.startDate,
    super.endDate,
    super.startRegisterDate,
    super.endRegisterDate,
    super.isActive = true,
    super.skipAcceptance = false,
    required super.durationHours,
    required super.price,
    required super.rating,
    required super.reviewCount,
    required super.studentCount,
    required super.teacher,
    required super.objectives,
    required super.sessionCount,
  });

  factory FormationModel.fromJson(Map<String, dynamic> json) {
    // Parse type from string
    FormationType parseType(String? typeStr) {
      switch (typeStr) {
        case 'batches':
          return FormationType.batches;
        case 'sessions':
          return FormationType.sessions;
        case 'individuals':
          return FormationType.individuals;
        default:
          return FormationType.sessions;
      }
    }

    return FormationModel(
      id: json['id']?.toString() ?? '',
      type: parseType(json['type'] as String?),
      title: (json['title'] ?? json['formation_name'] ?? json['batch_name'] ?? json['session_name'] ?? json['individual_name'] ?? '')?.toString() ?? '',
      description: json['description'] as String? ?? '',
      thumbnail: json['thumbnail'] as String?,
      category: json['category'] as String? ?? '',
      programId: json['program_id'] as String?,
      programName: json['program_name'] as String?,
      startDate: json['start_date'] != null ? DateTime.tryParse(json['start_date']) : null,
      endDate: json['end_date'] != null ? DateTime.tryParse(json['end_date']) : null,
      startRegisterDate: json['start_register_date'] != null ? DateTime.tryParse(json['start_register_date']) : null,
      endRegisterDate: json['end_register_date'] != null ? DateTime.tryParse(json['end_register_date']) : null,
      isActive: json['is_active'] as bool? ?? true,
      skipAcceptance: json['skip_acceptance'] as bool? ?? false,
      durationHours: json['duration_hours'] as int? ?? 0,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: json['review_count'] as int? ?? 0,
      studentCount: json['student_count'] as int? ?? 0,
      teacher: (json['teacher'] != null && json['teacher'] is Map<String, dynamic>)
          ? TeacherModel.fromJson(json['teacher'] as Map<String, dynamic>)
          : const TeacherModel(id: '', name: '', rating: 0),
      objectives: json['objectives'] != null ? List<String>.from(json['objectives'] as List) : [],
      sessionCount: json['session_count'] as int? ?? 0,
    );
  }
}

/// Enrollment Model
class EnrollmentModel extends Enrollment {
  const EnrollmentModel({
    required super.id,
    required super.formationId,
    required super.formationTitle,
    super.formationThumbnail,
    super.formationType,
    required super.progress,
    required super.enrolledAt,
    required super.isCompleted,
  });

  factory EnrollmentModel.fromJson(Map<String, dynamic> json) {
    // Handle both new format (enrollment data) and old format (formation data)
    // New format: formation_id, formation_title, formation_thumbnail
    // Old format: id as formation_id, title, thumbnail
    
    final hasNewFormat = json.containsKey('formation_id');
    
    final String id;
    final String formationId;
    final String formationTitle;
    final String? formationThumbnail;
    final String? formationType;
    final double progress;
    final DateTime enrolledAt;
    final bool isCompleted;
    
    if (hasNewFormat) {
      // New format from updated backend - with null safety
      id = json['id']?.toString() ?? '';
      formationId = json['formation_id']?.toString() ?? '';
      formationTitle = json['formation_title']?.toString() ?? '';
      formationThumbnail = json['formation_thumbnail']?.toString();
      formationType = json['formation_type']?.toString();
      progress = (json['progress'] as num?)?.toDouble() ?? 0.0;
      final enrolledAtStr = json['enrolled_at']?.toString();
      enrolledAt = enrolledAtStr != null 
          ? (DateTime.tryParse(enrolledAtStr) ?? DateTime.now())
          : DateTime.now();
      isCompleted = (json['is_completed'] as bool?) ?? false;
    } else {
      // Old format: Formation data with enrollment fields - with null safety
      formationId = json['id']?.toString() ?? '';
      id = 'enroll_${formationId}'; // Generate enrollment ID
      formationTitle = json['title']?.toString() ?? '';
      formationThumbnail = json['thumbnail']?.toString();
      formationType = json['type']?.toString();
      // Progress from old format: 0-100 or already 0-1
      final progressValue = (json['progress'] as num?)?.toDouble() ?? 0.0;
      progress = progressValue > 1 ? progressValue / 100 : progressValue;
      // enrolled_at might be present in old format too
      final enrolledAtStr = json['enrolled_at']?.toString();
      enrolledAt = enrolledAtStr != null 
          ? (DateTime.tryParse(enrolledAtStr) ?? DateTime.now())
          : DateTime.now();
      isCompleted = (json['is_completed'] as bool?) ?? false;
    }
    
    return EnrollmentModel(
      id: id,
      formationId: formationId,
      formationTitle: formationTitle,
      formationThumbnail: formationThumbnail,
      formationType: formationType,
      progress: progress,
      enrolledAt: enrolledAt,
      isCompleted: isCompleted,
    );
  }
}
