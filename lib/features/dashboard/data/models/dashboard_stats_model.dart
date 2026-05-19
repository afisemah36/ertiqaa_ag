import '../../domain/entities/dashboard_stats.dart';

/// TodaySessionInfo Model
class TodaySessionInfoModel extends TodaySessionInfo {
  const TodaySessionInfoModel({
    required super.sessionId,
    required super.sessionTitle,
    required super.formationId,
    required super.formationTitle,
    required super.sessionType,
    required super.durationMinutes,
    required super.scheduledDate,
    super.hasMaterials = false,
    super.description,
  });

  factory TodaySessionInfoModel.fromJson(Map<String, dynamic> json) {
    return TodaySessionInfoModel(
      sessionId: json['session_id']?.toString() ?? '',
      sessionTitle: json['session_title']?.toString() ?? '',
      formationId: json['formation_id']?.toString() ?? '',
      formationTitle: json['formation_title']?.toString() ?? '',
      sessionType: json['session_type']?.toString() ?? 'video',
      durationMinutes: (json['duration_minutes'] as int?) ?? 0,
      scheduledDate: json['scheduled_date'] != null 
          ? (DateTime.tryParse(json['scheduled_date'].toString()) ?? DateTime.now())
          : DateTime.now(),
      hasMaterials: json['has_materials'] as bool? ?? false,
      description: json['description']?.toString(),
    );
  }
}

/// Dashboard Stats Model
class DashboardStatsModel extends DashboardStats {
  const DashboardStatsModel({
    required super.enrolledFormations,
    required super.completedFormations,
    required super.certificatesEarned,
    required super.pendingExams,
    required super.overallProgress,
    super.nextSessionTitle,
    super.nextSessionDate,
    super.formationProgress,
    super.lastOpenedSession,
    super.nearCompletionFormations,
    super.totalLessons,
    super.weeklyLessons,
    super.todaySessions,
    super.overdueSessions,
  });

  factory DashboardStatsModel.fromJson(Map<String, dynamic> json) {
    return DashboardStatsModel(
      enrolledFormations: json['enrolled_formations'] as int,
      completedFormations: json['completed_formations'] as int,
      certificatesEarned: json['certificates_earned'] as int,
      pendingExams: json['pending_exams'] as int,
      overallProgress: (json['overall_progress'] as num).toDouble(),
      nextSessionTitle: json['next_session_title'] as String?,
      nextSessionDate: json['next_session_date'] != null
          ? DateTime.parse(json['next_session_date'] as String)
          : null,
      todaySessions: json['today_sessions'] != null
          ? (json['today_sessions'] as List)
              .map((e) => TodaySessionInfoModel.fromJson(e as Map<String, dynamic>))
              .toList()
          : const [],
      overdueSessions: json['overdue_sessions'] != null
          ? (json['overdue_sessions'] as List)
              .map((e) => TodaySessionInfoModel.fromJson(e as Map<String, dynamic>))
              .toList()
          : const [],
    );
  }
}
