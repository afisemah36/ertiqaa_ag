import 'package:flutter/foundation.dart';

/// Training Status - حالة التدريب
enum TrainingStatus {
  notStarted,         // لم يبدأ
  inProgress,         // قيد التقدم
  awaitingPhaseTest,  // في انتظار اختبار المرحلة
  awaitingLevelTest,  // في انتظار اختبار المستوى
  awaitingFinalTest,  // في انتظار الاختبار النهائي
  completed,          // مكتمل
}

/// Training Progress Entity - كيان تقدم التدريب
/// Tracks overall progress across all training types
@immutable
class TrainingProgress {
  final String id;
  final String formationId;
  final String studentId;

  // Session progress
  final int totalSessions;
  final int completedSessions;
  final int sessionsUntilNextTest;    // For individual training
  final String? currentSessionId;
  final String? lastCompletedSessionId;

  // Phase progress (Batch/Session types)
  final int totalPhases;
  final int completedPhases;
  final String? currentPhaseId;

  // Test progress
  final List<String> passedTestIds;
  final bool allPhaseTestsCompleted;
  final bool levelTestCompleted;
  final bool finalTestCompleted;

  // Overall status
  final TrainingStatus status;
  final double overallPercentage;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? lastAccessedAt;

  const TrainingProgress({
    required this.id,
    required this.formationId,
    required this.studentId,
    required this.totalSessions,
    this.completedSessions = 0,
    this.sessionsUntilNextTest = 0,
    this.currentSessionId,
    this.lastCompletedSessionId,
    this.totalPhases = 0,
    this.completedPhases = 0,
    this.currentPhaseId,
    this.passedTestIds = const [],
    this.allPhaseTestsCompleted = false,
    this.levelTestCompleted = false,
    this.finalTestCompleted = false,
    this.status = TrainingStatus.notStarted,
    this.overallPercentage = 0.0,
    this.startedAt,
    this.completedAt,
    this.lastAccessedAt,
  });

  /// Remaining sessions to complete
  int get remainingSessions => totalSessions - completedSessions;

  /// Session completion percentage
  double get sessionPercentage =>
      totalSessions > 0 ? (completedSessions / totalSessions) * 100 : 0.0;

  /// Phase completion percentage
  double get phasePercentage =>
      totalPhases > 0 ? (completedPhases / totalPhases) * 100 : 0.0;

  /// Check if training is complete
  bool get isCompleted => status == TrainingStatus.completed;

  /// Get status label in Arabic
  String get statusLabel {
    switch (status) {
      case TrainingStatus.notStarted:
        return 'لم يبدأ';
      case TrainingStatus.inProgress:
        return 'قيد التقدم';
      case TrainingStatus.awaitingPhaseTest:
        return 'في انتظار اختبار المرحلة';
      case TrainingStatus.awaitingLevelTest:
        return 'في انتظار اختبار المستوى';
      case TrainingStatus.awaitingFinalTest:
        return 'في انتظار الاختبار النهائي';
      case TrainingStatus.completed:
        return 'مكتمل';
    }
  }

  /// Create a copy with updated fields
  TrainingProgress copyWith({
    String? id,
    String? formationId,
    String? studentId,
    int? totalSessions,
    int? completedSessions,
    int? sessionsUntilNextTest,
    String? currentSessionId,
    String? lastCompletedSessionId,
    int? totalPhases,
    int? completedPhases,
    String? currentPhaseId,
    List<String>? passedTestIds,
    bool? allPhaseTestsCompleted,
    bool? levelTestCompleted,
    bool? finalTestCompleted,
    TrainingStatus? status,
    double? overallPercentage,
    DateTime? startedAt,
    DateTime? completedAt,
    DateTime? lastAccessedAt,
  }) {
    return TrainingProgress(
      id: id ?? this.id,
      formationId: formationId ?? this.formationId,
      studentId: studentId ?? this.studentId,
      totalSessions: totalSessions ?? this.totalSessions,
      completedSessions: completedSessions ?? this.completedSessions,
      sessionsUntilNextTest: sessionsUntilNextTest ?? this.sessionsUntilNextTest,
      currentSessionId: currentSessionId ?? this.currentSessionId,
      lastCompletedSessionId: lastCompletedSessionId ?? this.lastCompletedSessionId,
      totalPhases: totalPhases ?? this.totalPhases,
      completedPhases: completedPhases ?? this.completedPhases,
      currentPhaseId: currentPhaseId ?? this.currentPhaseId,
      passedTestIds: passedTestIds ?? this.passedTestIds,
      allPhaseTestsCompleted: allPhaseTestsCompleted ?? this.allPhaseTestsCompleted,
      levelTestCompleted: levelTestCompleted ?? this.levelTestCompleted,
      finalTestCompleted: finalTestCompleted ?? this.finalTestCompleted,
      status: status ?? this.status,
      overallPercentage: overallPercentage ?? this.overallPercentage,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TrainingProgress && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
