import '../../domain/entities/course.dart';
import '../../domain/entities/progress_entities.dart';
import 'progress_models.dart';

/// Course Model
class CourseModel extends Course {
  const CourseModel({
    required super.id,
    required super.formationId,
    required super.title,
    super.description,
    required super.orderIndex,
    super.sessions = const [],
    super.isCompleted = false,
    super.totalSessions = 0,
    super.completedSessions = 0,
  });

  factory CourseModel.fromJson(Map<String, dynamic> json) {
    return CourseModel(
      id: json['id'] as String,
      formationId: json['formation_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      orderIndex: json['order_index'] as int? ?? 0,
      isCompleted: json['is_completed'] as bool? ?? false,
      totalSessions: json['total_sessions'] as int? ?? 0,
      completedSessions: json['completed_sessions'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'formation_id': formationId,
      'title': title,
      'description': description,
      'order_index': orderIndex,
      'is_completed': isCompleted,
      'total_sessions': totalSessions,
      'completed_sessions': completedSessions,
    };
  }
}

/// Session Material Model
class SessionMaterialModel extends SessionMaterial {
  const SessionMaterialModel({
    required super.id,
    required super.sessionId,
    required super.type,
    required super.title,
    required super.url,
    super.thumbnail,
    super.durationSeconds,
    super.fileSize,
    super.isDownloaded = false,
  });

  factory SessionMaterialModel.fromJson(Map<String, dynamic> json) {
    return SessionMaterialModel(
      id: json['id'] as String? ?? '',
      // Accepter session_id ou seance_id (backend v2 utilise seance_id)
      sessionId: (json['session_id'] ?? json['seance_id']) as String? ?? '',
      type: json['type'] as String? ?? 'pdf',
      title: json['title'] as String? ?? '',
      url: json['url'] as String? ?? '',
      thumbnail: json['thumbnail'] as String?,
      durationSeconds: json['duration_seconds'] as int?,
      fileSize: json['file_size'] as int?,
      isDownloaded: json['is_downloaded'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'session_id': sessionId,
      'type': type,
      'title': title,
      'url': url,
      'thumbnail': thumbnail,
      'duration_seconds': durationSeconds,
      'file_size': fileSize,
      'is_downloaded': isDownloaded,
    };
  }
}
