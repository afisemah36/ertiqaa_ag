import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/utils/session_navigation_helper.dart';
import '../../domain/entities/progress_entities.dart';
import '../../domain/entities/course.dart';
import '../../domain/repositories/progress_repository.dart';

class ProgressController extends GetxController {
  final ProgressRepository repository;
  ProgressController({required this.repository});

  // Track formations where congratulations message was already shown (per app session)
  static final Set<String> _congratulationsShownForFormations = <String>{};

  // Sessions
  final RxList<Session> sessions = <Session>[].obs;
  final Rx<Session?> currentSession = Rx<Session?>(null);
  final Rx<Session?> lastSession = Rx<Session?>(null);
  final Rx<Session?> todaySession = Rx<Session?>(null);
  final Rx<CourseProgress?> courseProgress = Rx<CourseProgress?>(null);

  // Courses
  final RxList<Course> courses = <Course>[].obs;

  // Session Materials
  final RxList<SessionMaterial> currentSessionMaterials = <SessionMaterial>[].obs;

  // Quizzes
  final RxList<Quiz> quizzes = <Quiz>[].obs;
  final Rx<Quiz?> currentQuiz = Rx<Quiz?>(null);
  final RxList<QuizResult> quizResults = <QuizResult>[].obs;
  final Rx<QuizResult?> lastQuizResult = Rx<QuizResult?>(null);

  // Quiz state - now supports dynamic answers (int for MCQ, bool for T/F, String for text)
  final RxInt currentQuestionIndex = 0.obs;
  final RxMap<String, dynamic> selectedAnswers = <String, dynamic>{}.obs;
  final RxMap<String, String> textAnswers = <String, String>{}.obs;
  final RxInt timeRemaining = 0.obs;
  final RxBool isQuizActive = false.obs;
  Timer? _timer;
  int _startTime = 0;

  // Session Questions & Exercises
  final RxList<QuizQuestion> currentSessionQuestions = <QuizQuestion>[].obs;
  final RxList<Quiz> currentSessionExercises = <Quiz>[].obs;

  // UI state
  final RxBool isLoading = false.obs;
  final RxString currentFormationId = ''.obs;
  final RxString currentFormationTitle = ''.obs;
  final RxString currentFormationType = ''.obs; // 'batches', 'sessions', 'individuals'

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }

  // ===== COURSES =====

  Future<void> loadCourses(String formationId) async {
    isLoading.value = true;
    currentFormationId.value = formationId;

    final result = await repository.getCourses(formationId);
    result.fold(
          (f) => Get.snackbar('خطأ', f.message),
          (data) => courses.value = data,
    );

    isLoading.value = false;
  }

  // ===== TODAY'S SESSION =====

  Future<void> loadTodaySession(String formationId) async {
    final result = await repository.getTodaySession(formationId);
    result.fold(
          (f) => null,
          (data) => todaySession.value = data,
    );
  }

  Future<void> goToTodaysCourse() async {
    if (todaySession.value == null) {
      Get.snackbar(
        'لا يوجد مقرر',
        'لا يوجد مقرر مجدول لهذا اليوم',
        backgroundColor: Colors.orange.shade100,
        colorText: Colors.orange.shade900,
      );
      return;
    }

    currentSession.value = todaySession.value;
    await loadSessionMaterials(todaySession.value!.id);
    // Use helper to navigate to correct page based on session type
    SessionNavigationHelper.navigateToSession(
      sessionId: todaySession.value!.id,
      sessionType: todaySession.value!.type,
    );
  }

  /// Load formation data and open today's session for SessionDetailPage
  Future<void> loadFormationAndOpenTodaySession(String formationId) async {
    currentFormationId.value = formationId;

    // Load sessions first
    if (sessions.isEmpty || currentFormationId.value != formationId) {
      await loadSessions(formationId);
    }

    // Get today's session
    if (todaySession.value != null) {
      currentSession.value = todaySession.value;
      await loadSessionMaterials(todaySession.value!.id);
    } else {
      // Fallback: get the first incomplete session or the first session
      final nextSession = sessions.where((s) => !s.isCompleted).firstOrNull ?? sessions.firstOrNull;
      if (nextSession != null) {
        currentSession.value = nextSession;
        await loadSessionMaterials(nextSession.id);
      }
    }
  }

  // ===== SESSION MATERIALS =====

  Future<void> loadSessionMaterials(String sessionId) async {
    final result = await repository.getSessionMaterials(sessionId);
    result.fold(
          (f) {
        currentSessionMaterials.clear();
      },
          (data) {
        currentSessionMaterials.value = data;
      },
    );
  }

  List<SessionMaterial> get pdfMaterials {
    return currentSessionMaterials.where((m) => m.type == 'pdf').toList();
  }

  List<SessionMaterial> get videoMaterials {
    return currentSessionMaterials.where((m) => m.type == 'video').toList();
  }

  List<SessionMaterial> get audioMaterials {
    return currentSessionMaterials.where((m) => m.type == 'audio').toList();
  }

  // Main PDF material (first PDF in the list)
  SessionMaterial? get mainPdfMaterial => pdfMaterials.firstOrNull;

  // Other PDF materials (excluding the main one)
  List<SessionMaterial> get otherPdfMaterials {
    if (pdfMaterials.isEmpty) return [];
    return pdfMaterials.skip(1).toList();
  }

  // ===== SESSIONS =====

  Future<void> loadSessions(String formationId) async {
    isLoading.value = true;
    currentFormationId.value = formationId;

    final result = await repository.getSessions(formationId);
    result.fold(
          (f) => Get.snackbar('خطأ', f.message),
          (data) => sessions.value = data,
    );

    await loadCourseProgress(formationId);
    await loadLastSession(formationId);
    await loadTodaySession(formationId);
    isLoading.value = false;
  }

  Future<void> loadCourseProgress(String formationId) async {
    final result = await repository.getCourseProgress(formationId);
    result.fold((f) => null, (data) => courseProgress.value = data);
  }

  Future<void> loadLastSession(String formationId) async {
    final result = await repository.getLastSession(formationId);
    result.fold((f) => null, (data) => lastSession.value = data);
  }

  Future<void> openSession(String sessionId, {String? formationId}) async {
    isLoading.value = true;
    final effectiveFormationId = formationId ?? (currentFormationId.value.isNotEmpty ? currentFormationId.value : null);
    if (effectiveFormationId != null && effectiveFormationId.isNotEmpty) {
      currentFormationId.value = effectiveFormationId;
    }
    final result = await repository.getSession(sessionId, formationId: effectiveFormationId);
    result.fold(
          (f) {
        // Check if session is locked and show friendly alert instead of error
        if (f.message.contains('locked') || f.message.contains('Complete previous')) {
          _showSessionLockedAlert(sessionId);
        } else {
          Get.snackbar('خطأ', f.message);
        }
      },
          (session) async {
        currentSession.value = session;
        // Récupérer formation_id depuis la session si non fourni en paramètre
        if (currentFormationId.value.isEmpty && session.formationId.isNotEmpty) {
          currentFormationId.value = session.formationId;
          debugPrint('📌 [openSession] currentFormationId mis à jour depuis session: ${session.formationId}');
        }
        await loadSessionMaterials(sessionId);
        await loadSessionQuestions(sessionId);
        // Use helper to navigate to correct page based on session type
        SessionNavigationHelper.navigateToSession(
          sessionId: sessionId,
          sessionType: session.type,
          formationId: currentFormationId.value.isNotEmpty ? currentFormationId.value : effectiveFormationId,
        );
      },
    );
    isLoading.value = false;
  }

  /// Show alert when session is locked, with link to previous session
  void _showSessionLockedAlert(String lockedSessionId) {
    // Find the previous incomplete session
    final lockedSession = sessions.where((s) => s.id == lockedSessionId).firstOrNull;
    Session? previousSession;

    if (lockedSession != null) {
      // Find the last incomplete session before the locked one
      final sessionsBeforeLocked = sessions.where((s) =>
      s.orderIndex < lockedSession.orderIndex && !s.isCompleted
      ).toList();

      if (sessionsBeforeLocked.isNotEmpty) {
        // Get the first incomplete session
        sessionsBeforeLocked.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
        previousSession = sessionsBeforeLocked.first;
      }
    }

    // If no previous session found, try to get the last in-progress or available session
    previousSession ??= sessions.where((s) =>
    s.status == SessionStatus.inProgress || (s.status == SessionStatus.available && !s.isCompleted)
    ).firstOrNull;

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.lock_outline, color: Colors.orange.shade700, size: 28),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'المقرر مقفل',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'يجب إكمال المقرر السابق أولاً للمتابعة.',
              style: TextStyle(fontSize: 15, height: 1.5),
            ),
            if (previousSession != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.play_circle_filled, color: Colors.blue.shade700, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'المقرر المطلوب:',
                            style: TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            previousSession.title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.blue.shade800,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('إغلاق'),
          ),
          if (previousSession != null)
            ElevatedButton.icon(
              onPressed: () {
                Get.back();
                // Navigate to the previous session using helper
                currentSession.value = previousSession;
                loadSessionMaterials(previousSession!.id);
                loadSessionQuestions(previousSession.id);
                SessionNavigationHelper.navigateToSession(
                  sessionId: previousSession.id,
                  sessionType: previousSession.type,
                );
              },
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('الذهاب للمقرر'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
        ],
      ),
    );
  }

  /// Show dialog when quiz is required before session validation
  void _showQuizRequiredDialog(String sessionId) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.quiz_outlined, color: Colors.orange.shade700, size: 28),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'يجب إتمام الاختبار',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: const Text(
          'يجب إتمام الاختبار بنجاح قبل تأكيد المقرر',
          style: TextStyle(fontSize: 15, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('إغلاق'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Get.back();
              Get.toNamed(
                AppRoutes.randomQuiz
                    .replaceFirst(':type', 'seance')
                    .replaceFirst(':id', sessionId),
                parameters: {
                  if (currentFormationId.value.isNotEmpty)
                    'formation_id': currentFormationId.value,
                },
              );
            },
            icon: const Icon(Icons.quiz, size: 18),
            label: const Text('الذهاب للاختبار'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }

  /// Show dialog when previous session must be validated first
  void _showPreviousSessionRequiredDialog(String currentSessionId) {
    // Find the previous incomplete session
    final currentSession = sessions.where((s) => s.id == currentSessionId).firstOrNull;
    Session? previousSession;

    if (currentSession != null) {
      final sessionsBeforeCurrent = sessions.where((s) =>
      s.orderIndex < currentSession.orderIndex && !s.isCompleted
      ).toList();

      if (sessionsBeforeCurrent.isNotEmpty) {
        sessionsBeforeCurrent.sort((a, b) => b.orderIndex.compareTo(a.orderIndex));
        previousSession = sessionsBeforeCurrent.first;
      }
    }

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.lock_outline, color: Colors.orange.shade700, size: 28),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'يجب تأكيد المقرر السابق',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'يجب تأكيد المقرر السابق أولاً للمتابعة.',
              style: TextStyle(fontSize: 15, height: 1.5),
            ),
            if (previousSession != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.play_circle_filled, color: Colors.blue.shade700, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'المقرر المطلوب:',
                            style: TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            previousSession.title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.blue.shade800,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('إغلاق'),
          ),
          if (previousSession != null)
            ElevatedButton.icon(
              onPressed: () {
                Get.back();
                // Navigate to the previous session
                this.currentSession.value = previousSession;
                loadSessionMaterials(previousSession!.id);
                loadSessionQuestions(previousSession.id);
                SessionNavigationHelper.navigateToSession(
                  sessionId: previousSession.id,
                  sessionType: previousSession.type,
                );
              },
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('الذهاب للمقرر'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
        ],
      ),
    );
  }

  /// Load session data without navigating (for test intro page, etc.)
  Future<bool> loadSessionData(String sessionId, {String? formationId}) async {
    isLoading.value = true;
    final effectiveFormationId = formationId ?? (currentFormationId.value.isNotEmpty ? currentFormationId.value : null);
    final result = await repository.getSession(sessionId, formationId: effectiveFormationId);
    bool success = false;
    result.fold(
          (f) => Get.snackbar('خطأ', f.message),
          (session) {
        currentSession.value = session;
        success = true;
      },
    );
    isLoading.value = false;
    return success;
  }

  /// Load session-specific questions for display at the end of the session
  /// Fetches quiz questions from the API via /api/sessions/{id}/quiz
  Future<void> loadSessionQuestions(String sessionId) async {
    try {
      // Use the existing getQuiz method which calls /api/sessions/{id}/quiz
      final result = await repository.getQuiz(sessionId);
      result.fold(
            (failure) {
          // Clear questions if API fails - no mock data fallback
          currentSessionQuestions.clear();
        },
            (quiz) {
          // Set questions from the API response
          currentSessionQuestions.value = quiz.questions;
        },
      );
    } catch (e) {
      // Clear questions on error
      currentSessionQuestions.clear();
    }
  }

  /// Load session-specific exercises/quizzes
  Future<void> loadSessionExercises(String sessionId) async {
    // Don't load if no formation ID is set
    if (currentFormationId.value.isEmpty) {
      currentSessionExercises.clear();
      return;
    }

    isLoading.value = true;

    // Load quizzes associated with the session's formation
    final result = await repository.getQuizzes(currentFormationId.value);

    result.fold(
          (f) => currentSessionExercises.clear(),
          (quizList) => currentSessionExercises.value = quizList,
    );

    isLoading.value = false;
  }

  Future<void> markSessionComplete(String sessionId, {String? formationId}) async {
    // Use provided formationId or fallback to currentFormationId
    final effectiveFormationId = formationId ?? currentFormationId.value;

    if (effectiveFormationId.isEmpty) {
      debugPrint('❌ [PROGRESSION] Échec validation séance: formation_id manquant');
      Get.snackbar(
        'خطأ',
        'معرف الدورة مفقود',
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
      );
      return;
    }

    // Mettre à jour currentFormationId si pas encore défini
    if (currentFormationId.value.isEmpty) {
      currentFormationId.value = effectiveFormationId;
    }

    debugPrint('📝 [PROGRESSION] Validation séance: $sessionId pour formation: $effectiveFormationId');
    final result = await repository.markSessionComplete(sessionId, effectiveFormationId);
    // Utiliser effectiveFormationId (pas currentFormationId.value qui pourrait être vide)
    await loadSessions(effectiveFormationId);

    result.fold(
          (failure) {
        debugPrint('❌ [PROGRESSION] Échec validation séance: ${failure.message}');

        // Check if it's a quiz required error
        if (failure.message.contains('الاختبار') ||
            failure.message.contains('QUIZ_REQUIRED') ||
            failure.message.contains('quiz')) {
          _showQuizRequiredDialog(sessionId);
        }
        // Check if it's a previous session required error
        else if (failure.message.contains('السابقة') ||
            failure.message.contains('PREVIOUS_SESSION_REQUIRED') ||
            failure.message.contains('previous')) {
          _showPreviousSessionRequiredDialog(sessionId);
        }
        else {
          Get.snackbar(
            'خطأ',
            failure.message,
            backgroundColor: Colors.red.shade100,
            colorText: Colors.red.shade900,
          );
        }
      },
          (navigationData) {
        final isLastSession = navigationData['is_last_session'] as bool? ?? false;
        final nextDestination = navigationData['next_destination'] as String?;
        final nextSessionId = navigationData['next_session_id'] as String?;
        final responseFormationId = navigationData['formation_id'] as String? ?? effectiveFormationId;

        debugPrint('✅ [PROGRESSION] Séance validée: $sessionId | Dernière: $isLastSession | Destination: $nextDestination');

        if (isLastSession) {
          debugPrint('🎉 [PROGRESSION] Formation terminée: $responseFormationId');
          // Formation completed - show congratulations only once per formation
          if (!_congratulationsShownForFormations.contains(responseFormationId)) {
            _congratulationsShownForFormations.add(responseFormationId);
            Get.snackbar(
              'تهانينا! 🎉',
              'لقد أكملت جميع مقررات هذه الدورة!',
              backgroundColor: Colors.green.shade100,
              colorText: Colors.green.shade900,
              duration: const Duration(seconds: 4),
            );
          }

          // Navigate based on destination
          if (nextDestination == 'exam') {
            // Navigate to formation tests/exams page
            Get.offNamed(AppRoutes.formationTests.replaceFirst(':id', responseFormationId));
          } else if (currentFormationType.value == 'individuals') {
            // Individuals have no calendar — go to my-formation details
            Get.offNamed(AppRoutes.myFormationDetails.replaceFirst(':id', responseFormationId));
          } else {
            // Navigate to formation calendar
            Get.offNamed(AppRoutes.formationCalendar.replaceFirst(':id', responseFormationId));
          }
        } else if (nextSessionId != null) {
          // Navigate to next session
          _showNextSessionDialogWithId(nextSessionId);
        } else {
          // Fallback: try to get next session from local data
          _tryShowNextSessionDialog(sessionId);
        }
      },
    );
  }

  /// Show next session dialog using session ID (fetch from sessions list)
  void _showNextSessionDialogWithId(String nextSessionId) async {
    final nextSession = sessions.firstWhereOrNull((s) => s.id == nextSessionId);
    if (nextSession != null) {
      _showNextSessionDialog(nextSession);
    } else {
      // Session not in local list, navigate directly
      Get.offNamed(AppRoutes.sessionDetail.replaceFirst(':id', nextSessionId));
    }
  }

  /// Fallback method to find next session from local data
  void _tryShowNextSessionDialog(String currentSessionId) async {
    final nextSessionResult = await repository.getNextSession(currentFormationId.value, currentSessionId);
    nextSessionResult.fold(
          (f) => null,
          (nextSession) {
        if (nextSession != null) {
          _showNextSessionDialog(nextSession);
        }
      },
    );
  }

  void _showNextSessionDialog(Session nextSession) {
    Get.dialog(
      AlertDialog(
        title: const Text('تم إكمال المقرر! ✓'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('هل تريد الانتقال إلى المقرر التالي؟'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.play_circle_outline, color: Colors.blue),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      nextSession.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('البقاء هنا'),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              goToNextSession(nextSession);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('المقرر التالي', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> goToNextSession(Session nextSession) async {
    currentSession.value = nextSession;
    await loadSessionMaterials(nextSession.id);
    // Use helper for proper navigation based on session type
    SessionNavigationHelper.navigateToSession(
      sessionId: nextSession.id,
      sessionType: nextSession.type,
      useReplacement: true,
    );
  }

  Future<void> resumeLastSession() async {
    if (lastSession.value != null) {
      await openSession(lastSession.value!.id);
    }
  }

  /// Progression en % basée sur les étapes (nouveau système multi-étapes).
  /// Utilise courseProgress si disponible (données serveur), sinon fallback séances locales.
  double get progressPercentage {
    final cp = courseProgress.value;
    if (cp != null && cp.totalSteps > 0) {
      return ((cp.completedSteps / cp.totalSteps) * 100).clamp(0.0, 100.0);
    }
    if (cp != null && cp.progressPercentage > 0) {
      return cp.progressPercentage.clamp(0.0, 100.0);
    }
    // Fallback local sur les séances chargées
    if (sessions.isEmpty) return 0;
    final completed = sessions.where((s) => s.isCompleted).length;
    return ((completed / sessions.length) * 100).clamp(0.0, 100.0);
  }

  /// Nombre total d'étapes de progression
  int get totalSteps => courseProgress.value?.totalSteps ?? sessions.length;

  /// Nombre d'étapes complétées
  int get completedSteps => courseProgress.value?.completedSteps
      ?? sessions.where((s) => s.isCompleted).length;

  // Get course for a session
  Course? getCourseForSession(Session session) {
    if (session.courseId == null) return null;
    return courses.where((c) => c.id == session.courseId).firstOrNull;
  }

  // Check if a module/course is unlocked based on previous course completion
  bool isCourseUnlocked(String courseId) {
    final course = courses.where((c) => c.id == courseId).firstOrNull;
    if (course == null) return false;

    // First course is always unlocked
    if (course.orderIndex == 1) return true;

    // Check if previous course is completed
    final previousCourse = courses.where((c) => c.orderIndex == course.orderIndex - 1).firstOrNull;
    return previousCourse?.isCompleted ?? false;
  }

  // Get progress percentage for a specific course
  double getCourseProgress(String courseId) {
    final courseSessions = sessions.where((s) => s.courseId == courseId).toList();
    if (courseSessions.isEmpty) return 0;

    final completed = courseSessions.where((s) => s.isCompleted).length;
    // Toujours limiter entre 0 et 100%
    return ((completed / courseSessions.length) * 100).clamp(0.0, 100.0);
  }

  // ===== QUIZZES =====

  Future<void> loadQuizzes(String formationId) async {
    isLoading.value = true;
    final result = await repository.getQuizzes(formationId);
    result.fold(
          (f) => Get.snackbar('خطأ', f.message),
          (data) => quizzes.value = data,
    );

    await loadQuizResults(formationId);
    isLoading.value = false;
  }

  Future<void> loadQuizResults(String formationId) async {
    final result = await repository.getQuizResults(formationId);
    result.fold((f) => null, (data) => quizResults.value = data);
  }

  Future<void> startQuiz(String quizId) async {
    isLoading.value = true;
    final result = await repository.getQuiz(quizId);

    result.fold(
          (f) => Get.snackbar('خطأ', f.message),
          (quiz) {
        if (quiz.questions.isEmpty) {
          Get.snackbar('غير متاح', 'هذا الاختبار غير متاح بعد');
          return;
        }
        currentQuiz.value = quiz;
        currentQuestionIndex.value = 0;
        selectedAnswers.clear();
        textAnswers.clear();
        timeRemaining.value = quiz.timeMinutes * 60;
        isQuizActive.value = true;
        _startTime = DateTime.now().millisecondsSinceEpoch;
        _startTimer();
        Get.toNamed(AppRoutes.quiz.replaceFirst(':id', quizId));
      },
    );
    isLoading.value = false;
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (timeRemaining.value > 0) {
        timeRemaining.value--;
      } else {
        submitQuiz();
      }
    });
  }

  // Select answer for MCQ (int) or True/False (bool)
  void selectAnswer(String questionId, dynamic answer) {
    selectedAnswers[questionId] = answer;
  }

  // Set text answer for short text questions
  void setTextAnswer(String questionId, String answer) {
    textAnswers[questionId] = answer;
    // Also mark in selectedAnswers so isQuestionAnswered works
    if (answer.isNotEmpty) {
      selectedAnswers[questionId] = answer;
    } else {
      selectedAnswers.remove(questionId);
    }
  }

  void nextQuestion() {
    if (currentQuiz.value != null &&
        currentQuestionIndex.value < currentQuiz.value!.questions.length - 1) {
      currentQuestionIndex.value++;
    }
  }

  void previousQuestion() {
    if (currentQuestionIndex.value > 0) {
      currentQuestionIndex.value--;
    }
  }

  void goToQuestion(int index) {
    currentQuestionIndex.value = index;
  }

  bool isQuestionAnswered(int index) {
    if (currentQuiz.value == null) return false;
    final question = currentQuiz.value!.questions[index];
    return selectedAnswers.containsKey(question.id);
  }

  int get answeredCount => selectedAnswers.length;
  int get totalQuestions => currentQuiz.value?.questions.length ?? 0;

  Future<void> submitQuiz() async {
    if (currentQuiz.value == null) return;

    _timer?.cancel();
    isQuizActive.value = false;
    isLoading.value = true;

    final timeSpent = ((DateTime.now().millisecondsSinceEpoch - _startTime) / 1000).round();

    // Calculate score using new isAnswerCorrect method
    int correctCount = 0;
    for (var question in currentQuiz.value!.questions) {
      final userAnswer = selectedAnswers[question.id];
      if (userAnswer != null && question.isAnswerCorrect(userAnswer)) {
        correctCount++;
      }
    }

    final score = currentQuiz.value!.questions.isNotEmpty
        ? (correctCount / currentQuiz.value!.questions.length) * 100
        : 0.0;
    final passed = score >= currentQuiz.value!.passingScore;

    // Prepare answers map for backend — support all question types
    final answersMap = <String, int>{};
    selectedAnswers.forEach((key, value) {
      if (value is int) {
        answersMap[key] = value;
      } else if (value is bool) {
        // True/False: true → 1, false → 0
        answersMap[key] = value ? 1 : 0;
      } else if (value is String) {
        // ShortText: use hashCode as placeholder; backend should match by text
        // The actual text answer is sent separately in textAnswers
        answersMap[key] = value.hashCode;
      }
    });

    // Submit to backend via repository
    final result = await repository.submitQuiz(
      currentQuiz.value!.id,
      answersMap,
      timeSpent,
    );

    result.fold(
      (failure) {
        // Fallback or error handling
        debugPrint('Error submitting quiz: $failure');
        // Build corrections from local question data
        final corrections = currentQuiz.value!.questions.map((q) {
          final userAnswer = selectedAnswers[q.id];
          return QuizQuestionCorrection(
            id: q.id,
            question: q.question,
            type: q.type.name,
            options: q.options,
            userAnswer: userAnswer,
            correctAnswer: q.correctAnswer,
            isCorrect: userAnswer != null && q.isAnswerCorrect(userAnswer),
          );
        }).toList();

        final quizResult = QuizResult(
          id: 'result_${DateTime.now().millisecondsSinceEpoch}',
          quizId: currentQuiz.value!.id,
          quizTitle: currentQuiz.value!.title,
          score: score,
          correctAnswers: correctCount,
          totalQuestions: currentQuiz.value!.questions.length,
          passed: passed,
          completedAt: DateTime.now(),
          timeSpentSeconds: timeSpent,
          userAnswers: Map.fromEntries(
              selectedAnswers.entries.map((e) => MapEntry(e.key, e.value))
          ),
          questions: corrections,
        );
        lastQuizResult.value = quizResult;
        Get.offNamed(AppRoutes.quizResult.replaceFirst(':id', quizResult.id));
      },
      (quizResult) {
        // If API returned corrections, use them directly
        if (quizResult.questions != null && quizResult.questions!.isNotEmpty) {
          lastQuizResult.value = quizResult;
        } else {
          // Build corrections from local question data
          final corrections = currentQuiz.value!.questions.map((q) {
            final userAnswer = selectedAnswers[q.id];
            return QuizQuestionCorrection(
              id: q.id,
              question: q.question,
              type: q.type.name,
              options: q.options,
              userAnswer: userAnswer,
              correctAnswer: q.correctAnswer,
              isCorrect: userAnswer != null && q.isAnswerCorrect(userAnswer),
            );
          }).toList();

          lastQuizResult.value = QuizResult(
            id: quizResult.id,
            quizId: quizResult.quizId,
            quizTitle: quizResult.quizTitle,
            score: quizResult.score,
            correctAnswers: quizResult.correctAnswers,
            totalQuestions: quizResult.totalQuestions,
            passed: quizResult.passed,
            completedAt: quizResult.completedAt,
            timeSpentSeconds: quizResult.timeSpentSeconds,
            userAnswers: Map.fromEntries(
                selectedAnswers.entries.map((e) => MapEntry(e.key, e.value))
            ),
            questions: corrections,
          );
        }
        Get.offNamed(AppRoutes.quizResult.replaceFirst(':id', quizResult.id));
      },
    );

    isLoading.value = false;
  }

  /// Submit session exercises to backend
  /// This is called from session_exercises_page after answering questions
  Future<QuizResult?> submitSessionQuiz(String sessionId) async {
    if (currentSessionQuestions.isEmpty) return null;

    isLoading.value = true;

    // Calculate score locally first
    int correctCount = 0;
    final questions = currentSessionQuestions;

    for (var question in questions) {
      final userAnswer = selectedAnswers[question.id];
      if (userAnswer != null && question.isAnswerCorrect(userAnswer)) {
        correctCount++;
      }
    }

    final score = questions.isNotEmpty
        ? (correctCount / questions.length) * 100
        : 0.0;
    final passed = score >= randomQuizPassingScore.value;

    // Prepare answers map for backend
    final answersMap = <String, int>{};
    for (var question in questions) {
      final answer = selectedAnswers[question.id];
      if (answer != null && answer is int) {
        answersMap[question.id] = answer;
      }
    }

    // Submit to backend via repository
    final result = await repository.submitQuiz(
      sessionId, // Use sessionId as quizId for session-based quizzes
      answersMap,
      0, // timeSpentSeconds - could track this if needed
    );

    QuizResult? quizResult;
    result.fold(
          (failure) {
        Get.snackbar('خطأ', failure.message);
      },
          (apiResult) {
        // If API returned corrections, use them directly
        if (apiResult.questions != null && apiResult.questions!.isNotEmpty) {
          quizResult = apiResult;
          lastQuizResult.value = apiResult;
        } else {
          // API succeeded but didn't include corrections — build from local data
          final corrections = questions.map((q) {
            final userAnswer = selectedAnswers[q.id];
            return QuizQuestionCorrection(
              id: q.id,
              question: q.question,
              type: q.type.name,
              options: q.options,
              userAnswer: userAnswer,
              correctAnswer: q.correctAnswer,
              isCorrect: userAnswer != null && q.isAnswerCorrect(userAnswer),
            );
          }).toList();

          quizResult = QuizResult(
            id: apiResult.id,
            quizId: apiResult.quizId,
            quizTitle: apiResult.quizTitle,
            score: apiResult.score,
            correctAnswers: apiResult.correctAnswers,
            totalQuestions: apiResult.totalQuestions,
            passed: apiResult.passed,
            completedAt: apiResult.completedAt,
            timeSpentSeconds: apiResult.timeSpentSeconds,
            userAnswers: Map.fromEntries(
                selectedAnswers.entries.map((e) => MapEntry(e.key, e.value))
            ),
            questions: corrections,
          );
          lastQuizResult.value = quizResult;
        }
      },
    );

    // If backend call failed, create local result anyway
    if (quizResult == null) {
      // Build corrections from local data
      final corrections = questions.map((q) {
        final userAnswer = selectedAnswers[q.id];
        return QuizQuestionCorrection(
          id: q.id,
          question: q.question,
          type: q.type.name,
          options: q.options,
          userAnswer: userAnswer,
          correctAnswer: q.correctAnswer,
          isCorrect: userAnswer != null && q.isAnswerCorrect(userAnswer),
        );
      }).toList();

      quizResult = QuizResult(
        id: 'result_${DateTime.now().millisecondsSinceEpoch}',
        quizId: sessionId,
        quizTitle: currentSession.value?.title ?? 'Quiz',
        score: score,
        correctAnswers: correctCount,
        totalQuestions: questions.length,
        passed: passed,
        completedAt: DateTime.now(),
        timeSpentSeconds: 0,
        userAnswers: Map.fromEntries(
            selectedAnswers.entries.map((e) => MapEntry(e.key, e.value))
        ),
        questions: corrections,
      );
      lastQuizResult.value = quizResult;
    }

    // Clear answers for next time
    selectedAnswers.clear();
    isLoading.value = false;

    return quizResult;
  }


  /// Retry the current or last quiz
  Future<void> retryQuiz() async {
    final quizId = lastQuizResult.value?.quizId ?? currentQuiz.value?.id;
    if (quizId == null) {
      Get.snackbar('خطأ', 'لا يوجد اختبار لإعادة المحاولة');
      return;
    }

    Get.back(); // Close result page
    await startQuiz(quizId);
  }

  String formatTime(int seconds) {
    final minutes = (seconds / 60).floor();
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  // ============================================================================
  // NOUVEAU SYSTÈME DE QUIZ AVEC QUESTIONS ALÉATOIRES
  // ============================================================================

  // État pour le quiz aléatoire
  final RxString currentAssignmentId = ''.obs;
  final RxString randomQuizStatus = ''.obs; // 'assigned' ou 'submitted'
  final RxList<Map<String, dynamic>> randomQuizQuestions = <Map<String, dynamic>>[].obs;
  final RxMap<String, String> randomQuizAnswers = <String, String>{}.obs;
  final RxMap<String, dynamic> randomQuizResult = <String, dynamic>{}.obs;
  final RxInt randomQuizTimeLimit = 0.obs; // Durée en minutes
  final RxString randomQuizStartedAt = ''.obs; // Heure de début
  final RxInt randomQuizRemainingSeconds = 0.obs; // Temps restant du serveur
  final RxDouble randomQuizPassingScore = 60.0.obs; // Score de réussite depuis v2_formation_settings

  /// Charger les questions aléatoires pour une séance ou un test
  /// type: 'seance' ou 'test'
  /// id: ID de la séance ou du test
  /// formationId: formation context (optional — uses currentFormationId.value if absent)
  Future<void> loadRandomQuizQuestions(String type, String id, {String? formationId}) async {
    isLoading.value = true;
    // Reset all quiz state to avoid showing stale data from previous quiz
    randomQuizStatus.value = '';
    randomQuizQuestions.clear();
    randomQuizAnswers.clear();
    randomQuizResult.clear();

    // Always use the explicit formationId if provided; otherwise fall back to currentFormationId
    final effectiveFormationId = (formationId?.isNotEmpty == true)
        ? formationId!
        : currentFormationId.value;

    final result = await repository.getRandomQuizQuestions(
      type,
      id,
      formationId: effectiveFormationId.isNotEmpty ? effectiveFormationId : null,
    );

    result.fold(
          (failure) {
        debugPrint('❌ [QUIZ_API] loadRandomQuizQuestions FAILED: type=$type id=$id | error=${failure.message}');
        Get.snackbar(
          'خطأ في النظام',
          'تواصل مع الإدارة، يوجد خطأ في النظام',
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
          duration: const Duration(seconds: 5),
          icon: const Icon(Icons.warning_amber_rounded, color: Colors.red),
        );
      },
          (data) {
        // ── DEBUG LOGS ──────────────────────────────────────────────────────
        debugPrint('📦 [QUIZ_API] Response RAW for type=$type id=$id:');
        debugPrint('   status            = ${data['status']}');
        debugPrint('   question_count    = ${data['question_count']}');
        debugPrint('   time_limit_minutes= ${data['time_limit_minutes']} (type: ${data['time_limit_minutes']?.runtimeType})');
        debugPrint('   remaining_seconds = ${data['remaining_seconds']} (type: ${data['remaining_seconds']?.runtimeType})');
        debugPrint('   started_at        = ${data['started_at']}');
        debugPrint('   questions.length  = ${(data['questions'] as List? ?? []).length}');
        // ────────────────────────────────────────────────────────────────────

        randomQuizStatus.value = data['status'] as String? ?? 'assigned';

        if (randomQuizStatus.value == 'submitted') {
          // Quiz déjà soumis → afficher les résultats directement
          randomQuizResult.value = {
            'score_percentage': data['score_percentage'] ?? 0,
            'correct_count': data['correct_count'] ?? 0,
            'total_questions': data['total_questions'] ?? 0,
            'passed': data['passed'] ?? false,
            'completed_at': data['completed_at'],
          };

          // Charger les questions avec corrections
          final questions = data['questions'] as List? ?? [];
          randomQuizQuestions.value = questions.map((q) => q as Map<String, dynamic>).toList();
          debugPrint('📊 [QUIZ_API] Quiz already submitted: score=${data['score_percentage']} total_q=${data['total_questions']}');
        } else {
          // Quiz assigné, charger les questions
          currentAssignmentId.value = data['assignment_id'] as String? ?? data['quiz_id'] as String? ?? '';
          randomQuizTimeLimit.value = data['time_limit_minutes'] as int? ?? 10;
          randomQuizStartedAt.value = data['started_at'] as String? ?? '';
          // Use remaining_seconds from server for accurate timer (handles reconnection)
          randomQuizRemainingSeconds.value = data['remaining_seconds'] as int? ?? (randomQuizTimeLimit.value * 60);
          // Passing score from v2_formation_settings (via API)
          final rawPassing = data['passing_score'];
          randomQuizPassingScore.value = rawPassing == null
              ? 60.0
              : (rawPassing is double ? rawPassing : double.tryParse(rawPassing.toString()) ?? 60.0);
          final questions = data['questions'] as List? ?? [];

          // ── DEBUG LOGS ────────────────────────────────────────────────────
          debugPrint('⏱️  [QUIZ_API] Timer values after parsing:');
          debugPrint('   randomQuizTimeLimit     = ${randomQuizTimeLimit.value} min');
          debugPrint('   randomQuizRemainingSeconds = ${randomQuizRemainingSeconds.value} sec');
          debugPrint('   = ${randomQuizRemainingSeconds.value ~/ 60}m ${randomQuizRemainingSeconds.value % 60}s');
          debugPrint('   raw time_limit_minutes  = ${data['time_limit_minutes']} → cast as int? = ${data['time_limit_minutes'] as int?}');
          debugPrint('   raw remaining_seconds   = ${data['remaining_seconds']} → cast as int? = ${data['remaining_seconds'] as int?}');
          debugPrint('   questions from API      = ${questions.length}');
          // ─────────────────────────────────────────────────────────────────

          // Shuffle options for each question to avoid correct answer always being 'a'
          randomQuizQuestions.value = questions.map((q) {
            final question = Map<String, dynamic>.from(q as Map<String, dynamic>);
            final options = question['options'] as Map<String, dynamic>? ?? {};
            final availableKeys = ['a', 'b', 'c', 'd'].where((k) => options[k] != null).toList();
            availableKeys.shuffle();
            question['_shuffled_keys'] = availableKeys;
            return question;
          }).toList();
        }
      },
    );

    isLoading.value = false;
  }

  /// Soumettre les réponses du quiz aléatoire
  Future<void> submitRandomQuiz(String type, String id, {String? formationId}) async {
    // ── LOGS ÉTAT CONTROLLER AVANT ENVOI ──────────────────────────────────
    debugPrint('🎯 [CTRL_SUBMIT] ══════════════════════════════════════════════');
    debugPrint('   type                    = $type');
    debugPrint('   id                      = $id');
    debugPrint('   formationId (param)     = "$formationId"');
    debugPrint('   currentFormationId      = "${currentFormationId.value}"');
    debugPrint('   currentAssignmentId     = "${currentAssignmentId.value}"');
    debugPrint('   randomQuizAnswers.count = ${randomQuizAnswers.length}');
    debugPrint('   randomQuizAnswers       = ${randomQuizAnswers}');
    debugPrint('   randomQuizStatus        = "${randomQuizStatus.value}"');
    // ──────────────────────────────────────────────────────────────────────

    if (currentAssignmentId.value.isEmpty) {
      debugPrint('❌ [CTRL_SUBMIT] currentAssignmentId vide → impossible d\'envoyer');
      Get.snackbar('خطأ', 'لا يوجد اختبار للإرسال');
      return;
    }

    if (randomQuizAnswers.isEmpty) {
      debugPrint('⚠️ [CTRL_SUBMIT] Aucune réponse saisie');
      Get.snackbar('تنبيه', 'الرجاء الإجابة على الأسئلة أولاً');
      return;
    }

    isLoading.value = true;

    final effectiveFormationId = (formationId?.isNotEmpty == true)
        ? formationId!
        : currentFormationId.value;

    debugPrint('🚀 [CTRL_SUBMIT] Envoi vers datasource: effectiveFormId="$effectiveFormationId"');

    try {
      final result = await repository.submitRandomQuiz(
        type,
        id,
        currentAssignmentId.value,
        Map<String, String>.from(randomQuizAnswers),
        formationId: effectiveFormationId.isNotEmpty ? effectiveFormationId : null,
      );

      result.fold(
        (failure) {
          debugPrint('❌ [QUIZ_SUBMIT] Échec soumission: ${failure.message}');
          Get.snackbar(
            'خطأ في الإرسال',
            failure.message,
            backgroundColor: Colors.red.shade100,
            colorText: Colors.red.shade900,
            duration: const Duration(seconds: 4),
          );
        },
        (data) {
          randomQuizStatus.value = 'submitted';
          randomQuizResult.value = data;

          // Merger les corrections dans les questions existantes (conserver question_text + options)
          final correctionsList = data['questions'];
          if (correctionsList is List && correctionsList.isNotEmpty) {
            final correctionsMap = <String, Map<String, dynamic>>{};
            for (final c in correctionsList) {
              if (c is Map<String, dynamic>) {
                final qid = c['question_id']?.toString() ?? '';
                if (qid.isNotEmpty) correctionsMap[qid] = c;
              }
            }
            randomQuizQuestions.value = randomQuizQuestions.map((q) {
              final qid = q['id']?.toString() ?? '';
              final correction = correctionsMap[qid];
              return correction != null
                  ? <String, dynamic>{...q, ...correction}
                  : q;
            }).toList();
          }

          debugPrint('✅ [QUIZ_SUBMIT] Quiz soumis: score=${data['score_percentage']} passed=${data['passed']}');

          // Recharger les séances et la progression pour mettre à jour l'UI
          if (type == 'seance' && effectiveFormationId.isNotEmpty) {
            loadSessions(effectiveFormationId).then((_) {
              final updated = sessions.firstWhereOrNull((s) => s.id == id);
              if (updated != null) {
                currentSession.value = updated;
              }
            });
            // Aussi recharger la progression globale pour mettre à jour la barre de progression
            loadCourseProgress(effectiveFormationId);
          }

          // Afficher confirmation de succès avant navigation
          final passed = data['passed'] == true;
          Get.snackbar(
            passed ? 'أحسنت! ✓' : 'تم إرسال إجاباتك',
            passed
                ? 'لقد اجتزت الاختبار بنجاح'
                : 'تم تسجيل إجاباتك',
            backgroundColor:
                passed ? Colors.green.shade100 : Colors.blue.shade100,
            colorText:
                passed ? Colors.green.shade900 : Colors.blue.shade900,
            duration: const Duration(seconds: 2),
          );

          // Naviguer vers les résultats (passer formation_id pour que la page de résultats puisse recharger)
          Get.offNamed(
            '/random-quiz-results/$type/$id',
            parameters: effectiveFormationId.isNotEmpty
                ? {'formation_id': effectiveFormationId}
                : {},
          );
        },
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Charger les résultats du quiz aléatoire
  Future<void> loadRandomQuizResults(String type, String id) async {
    isLoading.value = true;

    final result = await repository.getRandomQuizResults(type, id);

    result.fold(
          (failure) {
        // Pas de résultats disponibles
      },
          (data) {
        randomQuizResult.value = data;
        randomQuizStatus.value = 'submitted';

        // Mettre à jour les questions avec les corrections
        final questions = data['questions'] as List? ?? [];
        randomQuizQuestions.value = questions.map((q) => q as Map<String, dynamic>).toList();
      },
    );

    isLoading.value = false;
  }

  /// Sélectionner une réponse pour le quiz aléatoire
  void selectRandomQuizAnswer(String questionId, String answer) {
    randomQuizAnswers[questionId] = answer;
  }

  /// Vérifier si une question du quiz aléatoire a été répondue
  bool isRandomQuizQuestionAnswered(String questionId) {
    return randomQuizAnswers.containsKey(questionId);
  }

  /// Réinitialiser le quiz aléatoire
  void resetRandomQuiz() {
    currentAssignmentId.value = '';
    randomQuizStatus.value = '';
    randomQuizQuestions.clear();
    randomQuizAnswers.clear();
    randomQuizResult.clear();
  }

  /// Obtenir les statistiques globales des quiz
  Future<Map<String, dynamic>> getQuizStatsData() async {
    final result = await repository.getQuizStats();
    return result.fold(
          (failure) => {},
          (data) => data,
    );
  }

  /// Obtenir l'historique des quiz
  Future<List<Map<String, dynamic>>> getQuizHistoryData() async {
    final result = await repository.getQuizHistoryList();
    return result.fold(
          (failure) => [],
          (data) => data,
    );
  }
}