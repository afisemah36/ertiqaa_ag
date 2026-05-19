import 'package:flutter/foundation.dart';
import 'progress_entities.dart';

/// Test Types - أنواع الاختبارات
enum TestType {
  sessionQuiz,  // اختبار المقرر (quiz at end of each session)
  phaseTest,    // اختبار المرحلة (test after completing a phase)
  levelTest,    // اختبار المستوى (test after completing all phases)
  finalTest,    // الاختبار النهائي (final certification test)
}

/// Test Status - حالة الاختبار
enum TestStatus {
  locked,       // مقفل - prerequisites not met
  available,    // متاح - can be taken
  inProgress,   // قيد التقدم - currently being taken
  passed,       // ناجح - passed successfully
  failed,       // راسب - failed (can retry unlimited times)
}

/// Training Test Entity - كيان اختبار التدريب
/// Represents all test types: session quiz, phase test, level test, final test
@immutable
class TrainingTest {
  final String id;
  final String formationId;
  final TestType type;
  final String? phaseId;              // For phase tests
  final String? sessionId;            // For session quizzes
  final int? triggerAfterSessions;    // For individual training
  final String title;
  final String? description;
  final List<QuizQuestion> questions;
  final int timeMinutes;
  final double passingScore;          // e.g., 60.0 for 60%
  final TestStatus status;
  final double? lastScore;
  final int attemptCount;             // Number of attempts (unlimited retries)
  final DateTime? completedAt;
  final DateTime? lastAttemptAt;

  const TrainingTest({
    required this.id,
    required this.formationId,
    required this.type,
    this.phaseId,
    this.sessionId,
    this.triggerAfterSessions,
    required this.title,
    this.description,
    required this.questions,
    required this.timeMinutes,
    required this.passingScore,
    this.status = TestStatus.locked,
    this.lastScore,
    this.attemptCount = 0,
    this.completedAt,
    this.lastAttemptAt,
  });

  /// Number of questions in this test
  int get questionCount => questions.length;

  /// Whether the test has been passed
  bool get isPassed => status == TestStatus.passed;

  /// Whether the test can be taken
  bool get canTake => status == TestStatus.available || status == TestStatus.failed;

  /// Get test type label in Arabic
  String get typeLabel {
    switch (type) {
      case TestType.sessionQuiz:
        return 'اختبار المقرر';
      case TestType.phaseTest:
        return 'اختبار المرحلة';
      case TestType.levelTest:
        return 'اختبار المستوى';
      case TestType.finalTest:
        return 'الاختبار النهائي';
    }
  }

  /// Get status label in Arabic
  String get statusLabel {
    switch (status) {
      case TestStatus.locked:
        return 'مقفل';
      case TestStatus.available:
        return 'متاح';
      case TestStatus.inProgress:
        return 'قيد التقدم';
      case TestStatus.passed:
        return 'ناجح';
      case TestStatus.failed:
        return 'راسب - يمكن الإعادة';
    }
  }

  /// Create a copy with updated fields
  TrainingTest copyWith({
    String? id,
    String? formationId,
    TestType? type,
    String? phaseId,
    String? sessionId,
    int? triggerAfterSessions,
    String? title,
    String? description,
    List<QuizQuestion>? questions,
    int? timeMinutes,
    double? passingScore,
    TestStatus? status,
    double? lastScore,
    int? attemptCount,
    DateTime? completedAt,
    DateTime? lastAttemptAt,
  }) {
    return TrainingTest(
      id: id ?? this.id,
      formationId: formationId ?? this.formationId,
      type: type ?? this.type,
      phaseId: phaseId ?? this.phaseId,
      sessionId: sessionId ?? this.sessionId,
      triggerAfterSessions: triggerAfterSessions ?? this.triggerAfterSessions,
      title: title ?? this.title,
      description: description ?? this.description,
      questions: questions ?? this.questions,
      timeMinutes: timeMinutes ?? this.timeMinutes,
      passingScore: passingScore ?? this.passingScore,
      status: status ?? this.status,
      lastScore: lastScore ?? this.lastScore,
      attemptCount: attemptCount ?? this.attemptCount,
      completedAt: completedAt ?? this.completedAt,
      lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TrainingTest && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
