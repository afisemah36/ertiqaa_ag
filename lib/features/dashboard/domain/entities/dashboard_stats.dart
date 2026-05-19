import 'package:flutter/foundation.dart';

/// Formation Progress Entity for per-formation breakdown
@immutable
class FormationProgress {
  final String formationId;
  final String title;
  final String? thumbnail;
  final double progress;
  final int completedSessions;
  final int totalSessions;
  /// Nouveau système : étapes totales (séances + tests)
  final int totalSteps;
  /// Nouveau système : étapes complétées
  final int completedSteps;
  final bool isNearCompletion;
  final String formationType;
  final Map<String, dynamic> typeStats;

  const FormationProgress({
    required this.formationId,
    required this.title,
    this.thumbnail,
    required this.progress,
    required this.completedSessions,
    required this.totalSessions,
    int? totalSteps,
    int? completedSteps,
    this.isNearCompletion = false,
    this.formationType = '',
    this.typeStats = const {},
  })  : totalSteps = totalSteps ?? totalSessions,
        completedSteps = completedSteps ?? completedSessions;
}

/// Last Session Info Entity
@immutable
class LastSessionInfo {
  final String sessionId;
  final String sessionTitle;
  final String formationTitle;
  final String formationId;
  final double formationProgress;

  const LastSessionInfo({
    required this.sessionId,
    required this.sessionTitle,
    required this.formationTitle,
    required this.formationId,
    required this.formationProgress,
  });
}

/// Today's Session Info Entity - مقرر اليوم
@immutable
class TodaySessionInfo {
  final String sessionId;
  final String sessionTitle;
  final String formationId;
  final String formationTitle;
  final String sessionType; // video, pdf, audio, exercise
  final int durationMinutes;
  final DateTime scheduledDate;
  final bool hasMaterials;
  final String? description;

  const TodaySessionInfo({
    required this.sessionId,
    required this.sessionTitle,
    required this.formationId,
    required this.formationTitle,
    required this.sessionType,
    required this.durationMinutes,
    required this.scheduledDate,
    this.hasMaterials = false,
    this.description,
  });
}

/// Dashboard Stats Entity - Enhanced
@immutable
class DashboardStats {
  final int enrolledFormations;
  final int completedFormations;
  final int certificatesEarned;
  final int pendingExams;
  final double overallProgress;
  final String? nextSessionTitle;
  final DateTime? nextSessionDate;
  
  // Enhanced fields
  final List<FormationProgress> formationProgress;
  final LastSessionInfo? lastOpenedSession;
  final List<FormationProgress> nearCompletionFormations;
  final int totalLessons;
  final int weeklyLessons;
  
  // Today's sessions - مقررات اليوم (one per enrolled formation)
  final List<TodaySessionInfo> todaySessions;

  // Overdue sessions - جلسات متأخرة (scheduled before today, not completed)
  final List<TodaySessionInfo> overdueSessions;

  const DashboardStats({
    required this.enrolledFormations,
    required this.completedFormations,
    required this.certificatesEarned,
    required this.pendingExams,
    required this.overallProgress,
    this.nextSessionTitle,
    this.nextSessionDate,
    this.formationProgress = const [],
    this.lastOpenedSession,
    this.nearCompletionFormations = const [],
    this.totalLessons = 0,
    this.weeklyLessons = 0,
    this.todaySessions = const [],
    this.overdueSessions = const [],
  });
  

}

