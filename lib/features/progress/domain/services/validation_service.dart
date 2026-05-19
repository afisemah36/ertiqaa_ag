import '../entities/progress_entities.dart';
import '../entities/phase.dart';
import '../entities/training_test.dart';
import '../entities/training_progress.dart';
import '../../../formations/domain/entities/formation.dart';

/// Validation Service - خدمة التحقق
/// Business logic for session validation, test unlocking, and progression enforcement
class ValidationService {
  /// Default passing score for all tests (unified across training types)
  static const double defaultPassingScore = 60.0;

  // ============================================
  // SESSION VALIDATION
  // ============================================

  /// Check if a session can be accessed
  /// Sessions are accessible if not locked (even after completion per requirements)
  bool canAccessSession(Session session) {
    return session.status != SessionStatus.locked;
  }

  /// Check if a session can be validated
  /// Session requires quiz to be passed for validation
  bool canValidateSession(Session session) {
    return session.quizPassed;
  }

  /// Get next session status based on current state
  SessionStatus getNextSessionStatus(Session session, bool quizPassed) {
    if (quizPassed) {
      return SessionStatus.completed;
    }
    if (session.status == SessionStatus.available) {
      return SessionStatus.inProgress;
    }
    return SessionStatus.quizPending;
  }

  /// Validate a session after quiz is passed
  Session validateSession(Session session) {
    return session.copyWith(
      status: SessionStatus.completed,
      isCompleted: true,
      quizPassed: true,
      validatedAt: DateTime.now(),
    );
  }

  /// Check if previous session is completed (for unlocking next session)
  bool isPreviousSessionCompleted(
    List<Session> sessions, 
    int currentIndex,
  ) {
    if (currentIndex == 0) return true; // First session is always available
    if (currentIndex >= sessions.length) return false;
    
    final previousSession = sessions[currentIndex - 1];
    return previousSession.status == SessionStatus.completed;
  }

  /// Update session lock states based on progression
  List<Session> updateSessionLockStates(List<Session> sessions) {
    final updatedSessions = <Session>[];
    
    for (int i = 0; i < sessions.length; i++) {
      final session = sessions[i];
      
      if (session.status == SessionStatus.completed) {
        // Already completed - keep as is
        updatedSessions.add(session);
      } else if (i == 0 || updatedSessions[i - 1].status == SessionStatus.completed) {
        // First session or previous completed - unlock
        updatedSessions.add(session.copyWith(
          status: session.status == SessionStatus.locked 
              ? SessionStatus.available 
              : session.status,
        ));
      } else {
        // Previous not completed - lock
        updatedSessions.add(session.copyWith(status: SessionStatus.locked));
      }
    }
    
    return updatedSessions;
  }

  // ============================================
  // PHASE VALIDATION
  // ============================================

  /// Check if all sessions in a phase are completed
  bool isPhaseSessionsCompleted(Phase phase, List<Session> sessions) {
    final phaseSessions = sessions.where(
      (s) => phase.sessionIds.contains(s.id)
    ).toList();
    
    // Guard: empty list means we don't have session data — not completed
    if (phaseSessions.isEmpty) return false;
    
    return phaseSessions.every((s) => s.status == SessionStatus.completed);
  }

  /// Check if a phase test can be unlocked
  bool canUnlockPhaseTest(
    Phase phase,
    List<Session> sessions,
    List<TrainingTest> tests,
  ) {
    // Phase sessions must be completed
    if (!isPhaseSessionsCompleted(phase, sessions)) return false;
    
    // Previous phases must be completed (including their tests)
    return true; // Simplified - full implementation would check previous phases
  }

  /// Complete a phase after test is passed
  Phase completePhase(Phase phase) {
    return phase.copyWith(
      isCompleted: true,
      completedAt: DateTime.now(),
    );
  }

  // ============================================
  // TEST VALIDATION
  // ============================================

  /// Check if a test can be taken
  bool canTakeTest(TrainingTest test) {
    return test.status == TestStatus.available || 
           test.status == TestStatus.failed; // Unlimited retries
  }

  /// Calculate test score from answers
  double calculateTestScore(
    TrainingTest test,
    Map<String, dynamic> answers,
  ) {
    if (test.questions.isEmpty) return 0.0;
    
    int correctCount = 0;
    for (final question in test.questions) {
      final userAnswer = answers[question.id];
      if (userAnswer != null && question.isAnswerCorrect(userAnswer)) {
        correctCount++;
      }
    }
    
    return (correctCount / test.questions.length) * 100;
  }

  /// Check if test is passed based on score
  bool isTestPassed(double score, double passingScore) {
    return score >= passingScore;
  }

  /// Complete a test after submission
  TrainingTest completeTest(
    TrainingTest test,
    double score,
    bool passed,
  ) {
    return test.copyWith(
      status: passed ? TestStatus.passed : TestStatus.failed,
      lastScore: score,
      attemptCount: test.attemptCount + 1,
      lastAttemptAt: DateTime.now(),
      completedAt: passed ? DateTime.now() : null,
    );
  }

  /// Unlock a test
  TrainingTest unlockTest(TrainingTest test) {
    return test.copyWith(status: TestStatus.available);
  }

  // ============================================
  // TRAINING TYPE SPECIFIC LOGIC
  // ============================================

  /// Check conditions for phase test unlock (Batch & Session training)
  bool shouldUnlockPhaseTest(
    Phase currentPhase,
    List<Session> sessions,
  ) {
    return isPhaseSessionsCompleted(currentPhase, sessions);
  }

  /// Check conditions for level test unlock (Batch & Session training)
  bool shouldUnlockLevelTest(
    List<Phase> phases,
    List<TrainingTest> phaseTests,
  ) {
    // All phases must be completed
    if (!phases.every((p) => p.isCompleted)) return false;
    
    // All phase tests must be passed
    return phaseTests
        .where((t) => t.type == TestType.phaseTest)
        .every((t) => t.status == TestStatus.passed);
  }

  /// Check conditions for final test unlock (all training types)
  bool shouldUnlockFinalTest(
    FormationType trainingType,
    List<Phase> phases,
    List<TrainingTest> tests,
    TrainingProgress progress,
  ) {
    switch (trainingType) {
      case FormationType.batches:
      case FormationType.sessions:
        // Level test must be passed
        final levelTest = tests.firstWhere(
          (t) => t.type == TestType.levelTest,
          orElse: () => throw Exception('Level test not found'),
        );
        return levelTest.status == TestStatus.passed;
        
      case FormationType.individuals:
        // All sessions and triggered tests must be completed
        return progress.completedSessions == progress.totalSessions &&
               tests
                   .where((t) => t.type != TestType.finalTest)
                   .every((t) => t.status == TestStatus.passed);
    }
  }

  /// Check if triggered test should unlock (Individual training)
  bool shouldUnlockTriggeredTest(
    TrainingTest test,
    int completedSessions,
  ) {
    if (test.triggerAfterSessions == null) return false;
    return completedSessions >= test.triggerAfterSessions!;
  }

  // ============================================
  // PROGRESS CALCULATION
  // ============================================

  /// Calculate overall training progress
  double calculateOverallProgress(
    FormationType trainingType,
    int completedSessions,
    int totalSessions,
    List<Phase> phases,
    List<TrainingTest> tests,
  ) {
    // Weight factors
    const sessionWeight = 0.6;
    const testWeight = 0.4;
    
    final sessionProgress = totalSessions > 0 
        ? completedSessions / totalSessions 
        : 0.0;
    
    final passedTests = tests.where((t) => t.status == TestStatus.passed).length;
    final totalTests = tests.length;
    final testProgress = totalTests > 0 ? passedTests / totalTests : 0.0;
    
    return ((sessionProgress * sessionWeight) + (testProgress * testWeight)) * 100;
  }

  /// Get training status based on current state
  TrainingStatus getTrainingStatus(
    FormationType trainingType,
    int completedSessions,
    int totalSessions,
    List<Phase> phases,
    List<TrainingTest> tests,
  ) {
    // Check if completed
    final finalTest = tests.firstWhere(
      (t) => t.type == TestType.finalTest,
      orElse: () => throw Exception('Final test not found'),
    );
    if (finalTest.status == TestStatus.passed) {
      return TrainingStatus.completed;
    }

    // Check test waiting states
    if (shouldUnlockFinalTest(trainingType, phases, tests, TrainingProgress(
      id: '',
      formationId: '',
      studentId: '',
      totalSessions: totalSessions,
      completedSessions: completedSessions,
    ))) {
      return TrainingStatus.awaitingFinalTest;
    }

    if (trainingType != FormationType.individuals) {
      if (shouldUnlockLevelTest(phases, tests)) {
        return TrainingStatus.awaitingLevelTest;
      }

      for (final phase in phases) {
        if (phase.isCompleted == false && 
            isPhaseSessionsCompleted(phase, [])) { // Would need sessions here
          return TrainingStatus.awaitingPhaseTest;
        }
      }
    }

    if (completedSessions == 0) {
      return TrainingStatus.notStarted;
    }

    return TrainingStatus.inProgress;
  }
}
