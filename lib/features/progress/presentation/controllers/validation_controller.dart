import 'package:get/get.dart';
import '../../domain/entities/progress_entities.dart';
import '../../domain/entities/phase.dart';
import '../../domain/entities/training_test.dart';
import '../../domain/entities/training_progress.dart';
import '../../domain/services/validation_service.dart';
import '../../../formations/domain/entities/formation.dart';

/// Validation Controller - مراقب التحقق
/// Manages session validation, test unlocking, and progression state
class ValidationController extends GetxController {
  final ValidationService _validationService = ValidationService();

  // ============================================
  // OBSERVABLES
  // ============================================
  
  /// Current training type
  final Rx<FormationType?> trainingType = Rx<FormationType?>(null);
  
  /// All sessions for current formation
  final RxList<Session> sessions = <Session>[].obs;
  
  /// All phases for current formation
  final RxList<Phase> phases = <Phase>[].obs;
  
  /// All tests for current formation
  final RxList<TrainingTest> tests = <TrainingTest>[].obs;
  
  /// Current training progress
  final Rx<TrainingProgress?> progress = Rx<TrainingProgress?>(null);
  
  /// Currently selected session
  final Rx<Session?> currentSession = Rx<Session?>(null);
  
  /// Currently active test
  final Rx<TrainingTest?> currentTest = Rx<TrainingTest?>(null);
  
  /// Loading state
  final RxBool isLoading = false.obs;
  
  /// Error message
  final RxString errorMessage = ''.obs;

  // ============================================
  // COMPUTED PROPERTIES
  // ============================================

  /// Get completed sessions count
  int get completedSessionsCount => 
      sessions.where((s) => s.status == SessionStatus.completed).length;

  /// Get available tests
  List<TrainingTest> get availableTests =>
      tests.where((t) => t.canTake).toList();

  /// Get next uncompleted session
  Session? get nextUncompletedSession {
    try {
      return sessions.firstWhere(
        (s) => s.status != SessionStatus.completed && 
               s.status != SessionStatus.locked,
      );
    } catch (_) {
      return null;
    }
  }

  /// Check if all sessions are completed
  bool get allSessionsCompleted =>
      sessions.isNotEmpty && 
      sessions.every((s) => s.status == SessionStatus.completed);

  // ============================================
  // INITIALIZATION
  // ============================================

  /// Initialize controller with formation data
  Future<void> initialize({
    required String formationId,
    required FormationType type,
    required List<Session> sessionList,
    required List<Phase> phaseList,
    required List<TrainingTest> testList,
  }) async {
    isLoading.value = true;
    
    try {
      trainingType.value = type;
      phases.value = phaseList;
      tests.value = testList;
      
      // Update session lock states based on progression
      sessions.value = _validationService.updateSessionLockStates(sessionList);
      
      // Initialize or load progress
      _initializeProgress(formationId);
      
      // Update test availability
      _updateTestAvailability();
      
    } catch (e) {
      errorMessage.value = 'خطأ في تحميل البيانات';
    } finally {
      isLoading.value = false;
    }
  }

  void _initializeProgress(String formationId) {
    progress.value = TrainingProgress(
      id: 'prog_${DateTime.now().millisecondsSinceEpoch}',
      formationId: formationId,
      studentId: 'current_user', // Would come from auth
      totalSessions: sessions.length,
      completedSessions: completedSessionsCount,
      totalPhases: phases.length,
      completedPhases: phases.where((p) => p.isCompleted).length,
      status: _calculateTrainingStatus(),
      overallPercentage: _calculateOverallProgress(),
      startedAt: completedSessionsCount > 0 ? DateTime.now() : null,
    );
  }

  // ============================================
  // SESSION ACTIONS
  // ============================================

  /// Check if session can be accessed
  bool canAccessSession(String sessionId) {
    final session = sessions.firstWhereOrNull((s) => s.id == sessionId);
    if (session == null) return false;
    return _validationService.canAccessSession(session);
  }

  /// Start a session
  void startSession(String sessionId) {
    final index = sessions.indexWhere((s) => s.id == sessionId);
    if (index == -1) return;
    
    final session = sessions[index];
    if (session.status != SessionStatus.available) return;
    
    sessions[index] = session.copyWith(status: SessionStatus.inProgress);
    currentSession.value = sessions[index];
  }

  /// Mark quiz as passed for a session
  Future<bool> passSessionQuiz(String sessionId) async {
    final index = sessions.indexWhere((s) => s.id == sessionId);
    if (index == -1) return false;
    
    final session = sessions[index];
    
    // Validate the session
    final validatedSession = _validationService.validateSession(session);
    sessions[index] = validatedSession;
    
    // Update lock states for remaining sessions
    sessions.value = _validationService.updateSessionLockStates(sessions);
    
    // Update progress
    _updateProgress();
    
    // Check for test unlocks
    _updateTestAvailability();
    
    return true;
  }

  /// Get session status for calendar display
  SessionStatus getSessionStatusForDay(DateTime day) {
    final daySessions = sessions.where((s) {
      if (s.scheduledDate == null) return false;
      return s.scheduledDate!.year == day.year &&
             s.scheduledDate!.month == day.month &&
             s.scheduledDate!.day == day.day;
    }).toList();
    
    if (daySessions.isEmpty) return SessionStatus.available;
    
    // Return the most significant status
    if (daySessions.any((s) => s.status == SessionStatus.completed)) {
      return SessionStatus.completed;
    }
    if (daySessions.any((s) => s.status == SessionStatus.quizPending)) {
      return SessionStatus.quizPending;
    }
    if (daySessions.any((s) => s.status == SessionStatus.inProgress)) {
      return SessionStatus.inProgress;
    }
    if (daySessions.any((s) => s.status == SessionStatus.locked)) {
      return SessionStatus.locked;
    }
    return SessionStatus.available;
  }

  // ============================================
  // TEST ACTIONS
  // ============================================

  /// Check if test can be taken
  bool canTakeTest(String testId) {
    final test = tests.firstWhereOrNull((t) => t.id == testId);
    if (test == null) return false;
    return _validationService.canTakeTest(test);
  }

  /// Submit test answers
  Future<bool> submitTest(
    String testId, 
    Map<String, dynamic> answers,
  ) async {
    final index = tests.indexWhere((t) => t.id == testId);
    if (index == -1) return false;
    
    final test = tests[index];
    
    // Calculate score
    final score = _validationService.calculateTestScore(test, answers);
    final passed = _validationService.isTestPassed(score, test.passingScore);
    
    // Update test
    tests[index] = _validationService.completeTest(test, score, passed);
    
    // If passed, update related entities
    if (passed) {
      await _handleTestPassed(test);
    }
    
    // Update progress
    _updateProgress();
    _updateTestAvailability();
    
    return passed;
  }

  Future<void> _handleTestPassed(TrainingTest test) async {
    switch (test.type) {
      case TestType.sessionQuiz:
        // Session quiz passing is handled in passSessionQuiz
        break;
        
      case TestType.phaseTest:
        // Complete the phase
        if (test.phaseId != null) {
          final phaseIndex = phases.indexWhere((p) => p.id == test.phaseId);
          if (phaseIndex != -1) {
            phases[phaseIndex] = _validationService.completePhase(phases[phaseIndex]);
          }
        }
        break;
        
      case TestType.levelTest:
        // Update progress
        if (progress.value != null) {
          progress.value = progress.value!.copyWith(
            levelTestCompleted: true,
            status: TrainingStatus.awaitingFinalTest,
          );
        }
        break;
        
      case TestType.finalTest:
        // Complete training
        if (progress.value != null) {
          progress.value = progress.value!.copyWith(
            finalTestCompleted: true,
            status: TrainingStatus.completed,
            completedAt: DateTime.now(),
          );
        }
        break;
    }
  }

  // ============================================
  // PRIVATE HELPERS
  // ============================================

  void _updateProgress() {
    if (progress.value == null) return;
    
    progress.value = progress.value!.copyWith(
      completedSessions: completedSessionsCount,
      completedPhases: phases.where((p) => p.isCompleted).length,
      passedTestIds: tests.where((t) => t.isPassed).map((t) => t.id).toList(),
      overallPercentage: _calculateOverallProgress(),
      status: _calculateTrainingStatus(),
      lastAccessedAt: DateTime.now(),
    );
  }

  void _updateTestAvailability() {
    if (trainingType.value == null) return;
    
    final updatedTests = <TrainingTest>[];
    
    for (final test in tests) {
      var updatedTest = test;
      
      switch (test.type) {
        case TestType.sessionQuiz:
          // Session quizzes are managed separately
          updatedTest = test;
          break;
          
        case TestType.phaseTest:
          if (test.phaseId != null) {
            final phase = phases.firstWhereOrNull((p) => p.id == test.phaseId);
            if (phase != null && 
                _validationService.shouldUnlockPhaseTest(phase, sessions)) {
              updatedTest = _validationService.unlockTest(test);
            }
          }
          break;
          
        case TestType.levelTest:
          if (_validationService.shouldUnlockLevelTest(phases, tests)) {
            updatedTest = _validationService.unlockTest(test);
          }
          break;
          
        case TestType.finalTest:
          if (progress.value != null &&
              _validationService.shouldUnlockFinalTest(
                trainingType.value!,
                phases,
                tests,
                progress.value!,
              )) {
            updatedTest = _validationService.unlockTest(test);
          }
          break;
      }
      
      // Handle individual training triggered tests
      if (trainingType.value == FormationType.individuals &&
          test.triggerAfterSessions != null &&
          _validationService.shouldUnlockTriggeredTest(
            test, 
            completedSessionsCount,
          )) {
        updatedTest = _validationService.unlockTest(test);
      }
      
      updatedTests.add(updatedTest);
    }
    
    tests.value = updatedTests;
  }

  double _calculateOverallProgress() {
    if (trainingType.value == null) return 0.0;
    
    return _validationService.calculateOverallProgress(
      trainingType.value!,
      completedSessionsCount,
      sessions.length,
      phases,
      tests,
    );
  }

  TrainingStatus _calculateTrainingStatus() {
    if (trainingType.value == null) return TrainingStatus.notStarted;
    
    return _validationService.getTrainingStatus(
      trainingType.value!,
      completedSessionsCount,
      sessions.length,
      phases,
      tests,
    );
  }

  // ============================================
  // CLEANUP
  // ============================================

  @override
  void onClose() {
    // Save progress if needed
    super.onClose();
  }
}
