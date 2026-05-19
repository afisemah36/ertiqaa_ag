import 'package:flutter/foundation.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/services/auth_service.dart';
import '../models/progress_models.dart';
import '../../domain/entities/progress_entities.dart';
import '../models/course_model.dart';
import 'package:get/get.dart';

abstract class ProgressRemoteDataSource {
  Future<List<SessionModel>> getSessions(String formationId);
  Future<SessionModel> getSession(String sessionId, {String? formationId});
  Future<Map<String, dynamic>> markSessionComplete(String sessionId, String formationId); // Returns navigation info
  Future<void> updateSessionProgress(String sessionId, int position, {int timeSpent = 0, String? formationId});
  Future<CourseProgressModel> getCourseProgress(String formationId);
  Future<SessionModel?> getLastSession(String formationId);

  Future<List<QuizModel>> getQuizzes(String formationId);
  Future<QuizModel> getQuiz(String quizId, {String? formationId});
  Future<QuizResultModel> submitQuiz(String quizId, Map<String, int> answers, int timeSpentSeconds, {String? formationId});
  Future<List<QuizResultModel>> getQuizResults(String formationId);

  // Methods for courses and materials
  Future<List<CourseModel>> getCourses(String formationId);
  Future<SessionModel?> getTodaySession(String formationId);
  Future<List<SessionMaterialModel>> getSessionMaterials(String sessionId);
  Future<SessionModel?> getNextSession(String formationId, String currentSessionId);

  // Nouveau système de quiz avec questions aléatoires
  Future<Map<String, dynamic>> getRandomQuizQuestions(String type, String id, {String? formationId});
  Future<Map<String, dynamic>> submitRandomQuiz(String type, String id, String assignmentId, Map<String, String> answers, {String? formationId});
  Future<Map<String, dynamic>> getRandomQuizResults(String type, String id);
  Future<Map<String, dynamic>> getQuizStats();
  Future<List<Map<String, dynamic>>> getQuizHistoryList();
}

class ProgressRemoteDataSourceImpl implements ProgressRemoteDataSource {
  final ApiClient _apiClient;

  ProgressRemoteDataSourceImpl({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  @override
  Future<List<CourseModel>> getCourses(String formationId) async {
    final response = await _apiClient.get(ApiEndpoints.formationCourses(formationId));

    final data = response.data;
    if (data['success'] != true) {
      return [];
    }

    final courses = data['data']['courses'] as List?;
    if (courses == null) return [];

    return courses.map((json) => CourseModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  @override
  Future<SessionModel?> getTodaySession(String formationId) async {
    // Fetch all sessions for the formation and find today's session
    final response = await _apiClient.get(ApiEndpoints.formationSessions(formationId));

    final data = response.data;
    if (data['success'] != true || data['data'] == null) {
      return null;
    }

    final sessions = data['data']['sessions'] as List? ?? [];
    final today = DateTime.now();
    final todayStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    // Find session scheduled for today
    for (final session in sessions) {
      final scheduledDate = session['scheduled_date'] as String?;
      if (scheduledDate == todayStr) {
        return SessionModel.fromJson(session as Map<String, dynamic>);
      }
    }

    return null;
  }

  @override
  Future<List<SessionMaterialModel>> getSessionMaterials(String sessionId) async {
    // Utiliser l'API séances v2
    final response = await _apiClient.get(ApiEndpoints.seanceMaterials(sessionId));

    final data = response.data;
    if (data['success'] != true) {
      return [];
    }

    final materials = data['data']['materials'] as List?;
    if (materials == null) {
      return [];
    }

    return materials.map((json) => SessionMaterialModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  @override
  Future<List<SessionModel>> getSessions(String formationId) async {
    final response = await _apiClient.get(ApiEndpoints.formationSessions(formationId));

    final data = response.data;
    if (data['success'] != true) {
      return [];
    }

    final sessions = data['data']['sessions'] as List?;
    if (sessions == null) return [];

    return sessions.map((json) => SessionModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  @override
  Future<SessionModel> getSession(String sessionId, {String? formationId}) async {
    // Utiliser l'API séances v2 avec formation_id si fourni
    final effectiveFormationId = formationId ?? _getCurrentFormationId();
    final response = await _apiClient.get(
        ApiEndpoints.seanceDetails(sessionId, formationId: effectiveFormationId.isNotEmpty ? effectiveFormationId : null)
    );

    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Session not found');
    }

    return SessionModel.fromJson(data['data'] as Map<String, dynamic>);
  }

  @override
  Future<Map<String, dynamic>> markSessionComplete(String sessionId, String formationId) async {
    // Use the sessions complete endpoint which returns navigation info
    // formation_id is required to identify which formation context the session belongs to
    final response = await _apiClient.post(
      ApiEndpoints.completeSession(sessionId),
      data: {'formation_id': formationId},
    );

    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to complete session');
    }

    // Return navigation data from backend
    final responseData = data['data'] as Map<String, dynamic>? ?? {};
    return {
      'is_last_session': responseData['is_last_session'] ?? false,
      'next_destination': responseData['next_destination'] ?? 'next_lesson',
      'next_session_id': responseData['next_session_id'],
      'formation_id': responseData['formation_id'],
    };
  }

  @override
  Future<void> updateSessionProgress(
      String sessionId,
      int position, {
        int timeSpent = 0,
        String? formationId,
      }) async {
    // ✅ FIX: envoyer formation_id pour que le PHP identifie le bon enrollment
    // sans ambiguïté quand deux formations partagent le même programme
    await _apiClient.post(
      ApiEndpoints.updatePosition(sessionId),
      data: {
        'position': position,
        if (timeSpent > 0) 'time_spent': timeSpent,
        if (formationId != null && formationId.isNotEmpty) 'formation_id': formationId,
      },
    );
  }

  @override
  Future<CourseProgressModel> getCourseProgress(String formationId) async {
    final response = await _apiClient.get(ApiEndpoints.progressFormation(formationId));

    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to get progress');
    }

    final progressData = data['data'] as Map<String, dynamic>;
    if (progressData['formation_id'] == null) {
      progressData['formation_id'] = formationId;
    }
    return CourseProgressModel.fromJson(progressData);
  }

  @override
  Future<SessionModel?> getLastSession(String formationId) async {
    try {
      final response = await _apiClient.get(ApiEndpoints.dashboard);

      final data = response.data;
      if (data['success'] != true) return null;

      final lastSession = data['data']['last_opened_session'];
      if (lastSession == null) return null;

      // Fetch full session details
      return getSession(lastSession['session_id'] as String);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<List<QuizModel>> getQuizzes(String formationId) async {
    // Quizzes are fetched per session via the session quiz endpoint
    // Return empty list, quizzes are loaded from individual sessions
    return [];
  }

  @override
  Future<QuizModel> getQuiz(String quizId, {String? formationId}) async {
    // Le quizId est en fait le seanceId pour les quiz de séance
    // IMPORTANT: Utiliser l'API simple /api/quiz/seance/{id}?student_id=xxx&formation_id=xxx
    // pour assurer la persistance des questions (retourne quiz existant ou en crée un nouveau)
    try {
      // Récupérer le student_id depuis AuthService
      final studentId = await _getStudentId();
      final effectiveFormationId = formationId ?? _getCurrentFormationId();


      String endpoint;
      if (studentId.isNotEmpty && effectiveFormationId.isNotEmpty) {
        // Utiliser l'endpoint simple avec student_id et formation_id pour la persistance
        endpoint = ApiEndpoints.simpleQuizSeance(quizId, studentId, effectiveFormationId);
      } else {
        // Fallback à l'ancien endpoint (pas de persistance)
        endpoint = ApiEndpoints.seanceQuiz(quizId);
      }

      final response = await _apiClient.get(endpoint);

      final data = response.data;
      if (data['success'] != true) {
        throw Exception(data['message'] ?? 'Quiz not found');
      }

      if (data['data'] == null) {
        throw Exception('Quiz not available');
      }

      final responseData = data['data'] as Map<String, dynamic>;

      // Vérifier le statut du quiz (completed = déjà soumis)
      final status = responseData['status'] as String? ?? 'in_progress';

      // Le nouvel endpoint retourne: { quiz_id, seance, question_count, questions: [...], status }
      Map<String, dynamic>? quizData;
      List? questionsData;

      if (responseData.containsKey('quiz_id') && responseData.containsKey('questions')) {
        // Nouvel endpoint simple: { quiz_id, seance: {...}, questions: [...], status }
        final seanceInfo = responseData['seance'] as Map<String, dynamic>? ?? {};
        quizData = {
          'id': responseData['quiz_id'],
          'title': seanceInfo['title'] ?? 'Quiz',
          'session_id': responseData['seance']?['id'] ?? quizId,
          'time_minutes': responseData['time_limit_minutes'] ?? 15,
          'passing_score': (responseData['passing_score'] as num?)?.toDouble() ?? 60.0,
          'status': status,
        };
        questionsData = responseData['questions'] as List?;

        // Si le quiz est complété, inclure les résultats
        if (status == 'completed' && responseData.containsKey('result')) {
          final result = responseData['result'] as Map<String, dynamic>?;
          quizData['last_score'] = result?['score'];
          quizData['is_completed'] = true;
        }
      } else if (responseData.containsKey('quiz')) {
        // Ancien format: { seance_id: ..., quiz: { id, questions: [...], ... } }
        quizData = responseData['quiz'] as Map<String, dynamic>?;
        questionsData = quizData?['questions'] as List?;
      } else if (responseData.containsKey('id') && responseData.containsKey('questions')) {
        // Format direct: quiz object
        quizData = responseData;
        questionsData = responseData['questions'] as List?;
      }

      if (quizData == null) {
        throw Exception('Quiz not available');
      }

      // Merge quiz data with questions for the model
      final mergedData = <String, dynamic>{
        ...quizData,
        'questions': questionsData ?? [],
      };

      return QuizModel.fromJson(mergedData);
    } catch (e) {
      if (e.toString().contains('404') || e.toString().contains('not available')) {
        throw Exception('Quiz not available');
      }
      rethrow;
    }
  }

  @override
  Future<QuizResultModel> submitQuiz(String quizId, Map<String, int> answers, int timeSpentSeconds, {String? formationId}) async {
    // Récupérer le student_id depuis AuthService
    final studentId = await _getStudentId();
    final effectiveFormationId = formationId ?? _getCurrentFormationId();

    // Convert Map<String, int> to Map<String, String> for API (answers are letter keys like 'a', 'b', 'c')
    // L'API simple attend des réponses sous forme de lettres (a, b, c, d)
    // ⚠️ Cette conversion suppose que les options sont en ordre alphabétique (a=0, b=1, c=2, d=3).
    // Cela fonctionne car APISimpleQuizController NE mélange PAS les options.
    final answersData = <String, dynamic>{};
    answers.forEach((questionId, answerIndex) {
      // Guard: s'assurer que l'index est dans les limites [0, 3]
      if (answerIndex >= 0 && answerIndex <= 3) {
        final letter = String.fromCharCode(97 + answerIndex); // 97 = 'a'
        answersData[questionId] = letter;
      } else {
        debugPrint('⚠️ [submitQuiz] Invalid answer index $answerIndex for question $questionId');
      }
    });

    String endpoint;
    if (studentId.isNotEmpty && effectiveFormationId.isNotEmpty) {
      // Utiliser l'endpoint simple avec student_id et formation_id pour la persistance
      endpoint = ApiEndpoints.simpleQuizSubmit(quizId, studentId, effectiveFormationId);
    } else {
      // Fallback à l'ancien endpoint
      endpoint = ApiEndpoints.submitSeanceQuiz(quizId);
    }

    final response = await _apiClient.post(
      endpoint,
      data: {
        'answers': answersData,
        'time_spent_seconds': timeSpentSeconds,
      },
    );

    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to submit quiz');
    }

    final resultData = data['data'] as Map<String, dynamic>;

    // Parse corrections from the API response
    // Backend may return corrections under 'results', 'questions', or 'answers' key
    final correctionsRaw = resultData['results'] as List?
        ?? resultData['questions'] as List?
        ?? resultData['answers'] as List?
        ?? [];
    final corrections = correctionsRaw.isNotEmpty
        ? correctionsRaw
        .map((q) => QuizQuestionCorrection.fromJson(q as Map<String, dynamic>))
        .toList()
        : null;

    return QuizResultModel(
      id: 'result_${DateTime.now().millisecondsSinceEpoch}',
      quizId: quizId,
      quizTitle: resultData['quiz_title'] as String? ?? '',
      score: (resultData['score'] as num?)?.toDouble() ?? 0.0,
      correctAnswers: (resultData['correct_answers'] as num?)?.toInt()
          ?? (resultData['correct_count'] as num?)?.toInt()
          ?? 0,
      totalQuestions: (resultData['total_questions'] as num?)?.toInt() ?? 0,
      passed: resultData['passed'] as bool? ?? false,
      completedAt: DateTime.now(),
      timeSpentSeconds: timeSpentSeconds,
      questions: corrections,
    );
  }

  @override
  Future<List<QuizResultModel>> getQuizResults(String formationId) async {
    final response = await _apiClient.get(ApiEndpoints.progressHistory);

    final data = response.data;
    if (data['success'] != true) {
      return [];
    }

    final quizzes = data['data']['completed_quizzes'] as List?;
    if (quizzes == null) return [];

    return quizzes.map((json) {
      final quizData = json as Map<String, dynamic>;
      return QuizResultModel(
        id: quizData['id'] as String? ?? '',
        quizId: quizData['quiz_id'] as String? ?? '',
        quizTitle: quizData['title'] as String? ?? '',
        score: (quizData['score'] as num?)?.toDouble() ?? 0.0,
        correctAnswers: 0, // Not provided in history
        totalQuestions: 0, // Not provided in history
        passed: quizData['passed'] as bool? ?? false,
        completedAt: quizData['completed_at'] != null
            ? DateTime.parse(quizData['completed_at'])
            : DateTime.now(),
        timeSpentSeconds: 0,
      );
    }).toList();
  }

  @override
  Future<SessionModel?> getNextSession(String formationId, String currentSessionId) async {
    try {
      // Get all sessions and find the next one
      final sessions = await getSessions(formationId);

      final currentIndex = sessions.indexWhere((s) => s.id == currentSessionId);
      if (currentIndex == -1 || currentIndex >= sessions.length - 1) {
        return null;
      }

      return sessions[currentIndex + 1];
    } catch (e) {
      return null;
    }
  }

  // ============================================================================
  // NOUVEAU SYSTÈME DE QUIZ AVEC QUESTIONS ALÉATOIRES
  // ============================================================================

  @override
  Future<Map<String, dynamic>> getRandomQuizQuestions(String type, String id, {String? formationId}) async {
    // Récupérer le student_id depuis AuthService
    final studentId = _apiClient.isAuthenticated
        ? await _getStudentId()
        : '';
    final effectiveFormationId = formationId ?? _getCurrentFormationId();

    // ── LOGS PRÉ-GET ──────────────────────────────────────────────────────
('📋 [QUIZ_GET] ══════════════════════════════════════════════════');
('   type             = $type');
('   id               = $id');
('   studentId        = "$studentId"  ${studentId.isEmpty ? "⚠️ VIDE" : "✓"}');
('   effectiveFormId  = "$effectiveFormationId"  ${effectiveFormationId.isEmpty ? "⚠️ VIDE → endpoint fallback!" : "✓"}');
('   formationId (arg)= "$formationId"');
    // ──────────────────────────────────────────────────────────────────────

    String endpoint;
    switch (type) {
      case 'seance':
      // Utiliser le nouvel endpoint simple qui fonctionne avec student_id et formation_id en query param
        if (studentId.isNotEmpty && effectiveFormationId.isNotEmpty) {
          endpoint = ApiEndpoints.simpleQuizSeance(id, studentId, effectiveFormationId);
        } else {
          endpoint = ApiEndpoints.assessmentSeance(id);
        }
        break;
      case 'phase':
      case 'phase_test':
        endpoint = ApiEndpoints.assessmentPhase(id, formationId: effectiveFormationId);
        break;
      case 'level':
      case 'level_test':
        endpoint = ApiEndpoints.assessmentLevel(id, formationId: effectiveFormationId);
        break;
      case 'final':
      case 'final_exam':
        endpoint = ApiEndpoints.assessmentFinalExam(id);
        break;
      case 'lesson_test':
        endpoint = ApiEndpoints.assessmentLesson(id, formationId: effectiveFormationId);
        break;
      default:
        endpoint = ApiEndpoints.quizQuestions(type, id);
    }

    final response = await _apiClient.get(endpoint);

    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to get quiz questions');
    }

    final quizData = data['data'] as Map<String, dynamic>;

    // Vérifier si le quiz est déjà complété
    final status = quizData['status'] as String? ?? 'in_progress';

    if (status == 'completed') {
      // Quiz déjà complété → retourner les résultats
      final result = quizData['result'] as Map<String, dynamic>? ?? {};
      // Convertir le score en double (peut être string depuis l'API)
      final scoreValue = result['score'] ?? quizData['score'] ?? 0;
      final scoreDouble = (scoreValue is String) ? (double.tryParse(scoreValue) ?? 0.0) : (scoreValue as num).toDouble();
      return {
        'assignment_id': quizData['quiz_id'] ?? quizData['assessment_id'] ?? id,
        'status': 'submitted',
        'score_percentage': scoreDouble,
        'score': scoreDouble,
        'correct_count': result['correct_count'] ?? quizData['correct_answers'] ?? 0,
        'total_questions': result['total_questions'] ?? quizData['question_count'] ?? 0,
        'passed': result['passed'] ?? quizData['passed'] ?? false,
        'completed_at': result['completed_at'] ?? quizData['completed_at'],
        'questions': _transformQuestionsWithCorrections(quizData['questions'] as List? ?? []),
      };
    }

    // ── DEBUG LOGS ────────────────────────────────────────────────────────
('🌐 [QUIZ_GET] RAW quizData fields:');
('   endpoint          = $endpoint');
('   quiz_id           = ${quizData['quiz_id']}');
('   status            = ${quizData['status']}');
('   question_count    = ${quizData['question_count']} (${quizData['question_count']?.runtimeType})');
('   time_limit_minutes= ${quizData['time_limit_minutes']} (${quizData['time_limit_minutes']?.runtimeType})');
('   remaining_seconds = ${quizData['remaining_seconds']} (${quizData['remaining_seconds']?.runtimeType})');
('   started_at        = ${quizData['started_at']}');
('   questions.count   = ${(quizData['questions'] as List? ?? []).length}');
    // ─────────────────────────────────────────────────────────────────────

    // Normaliser time_limit_minutes en int (l'API peut retourner un int ou double)
    final rawTimeLimit = quizData['time_limit_minutes'];
    final timeLimitMinutes = rawTimeLimit == null
        ? 10
        : (rawTimeLimit is int ? rawTimeLimit : int.tryParse(rawTimeLimit.toString()) ?? 10);

    // Normaliser remaining_seconds en int
    final rawRemaining = quizData['remaining_seconds'];
    final remainingSeconds = rawRemaining == null
        ? null
        : (rawRemaining is int ? rawRemaining : int.tryParse(rawRemaining.toString()));
('🔧 [DATASOURCE] After normalization: timeLimitMinutes=$timeLimitMinutes remainingSeconds=$remainingSeconds');

    // Le nouvel endpoint retourne: { quiz_id, seance, question_count, time_limit_minutes,
    //   started_at, remaining_seconds, questions: [...] }
    return {
      'assignment_id': quizData['quiz_id'] ?? quizData['assessment_id'] ?? id,
      'status': 'assigned',
      'time_limit_minutes': timeLimitMinutes,
      'started_at': quizData['started_at'] ?? '',
      'remaining_seconds': remainingSeconds,
      'questions': _transformQuestions(quizData['questions'] as List? ?? []),
    };
  }

  /// Transformer les questions avec corrections (pour quiz complété)
  List<Map<String, dynamic>> _transformQuestionsWithCorrections(List questions) {
    return questions.map((q) {
      final question = q as Map<String, dynamic>;

      // Transformer les options de List [{key, text}] vers Map {a: text, b: text, ...}
      final optionsData = question['options'];
      Map<String, dynamic> optionsMap = {};

      if (optionsData is List) {
        for (var opt in optionsData) {
          if (opt is Map) {
            final key = opt['key'] as String? ?? '';
            final text = opt['text'] as String? ?? '';
            if (key.isNotEmpty) {
              optionsMap[key] = text;
            }
          }
        }
      } else if (optionsData is Map) {
        optionsMap = Map<String, dynamic>.from(optionsData);
      }

      return {
        'id': question['id'] ?? '',
        'question_text': question['question_text'] ?? '',
        'question_type': question['question_type'] ?? 'multiple_choice',
        'options': optionsMap,
        'correct_answer': question['correct_answer'],
        'user_answer': question['user_answer'],
        'is_correct': question['is_correct'] == true || question['is_correct'] == 1 || question['is_correct'] == '1',
        'explanation': question['explanation'],
      };
    }).toList();
  }

  /// Récupérer le student_id depuis AuthService
  Future<String> _getStudentId() async {
    // Import AuthService from core/services
    final authService = AuthService();
    return authService.studentId ?? '';
  }

  /// ✅ FIX: formation_id doit toujours être passé explicitement par les appelants.
  /// Cette méthode ne fait plus d'introspection GetX qui était non fiable
  /// et pouvait retourner le mauvais formation_id quand deux formations
  /// partagent le même programme.
  String _getCurrentFormationId() {
    // Ne pas tenter de deviner le formation_id via GetX — trop risqué.
    // Les méthodes qui en ont besoin doivent recevoir formationId en paramètre.
    assert(() {
      debugPrint('⚠️ [ProgressDataSource] _getCurrentFormationId() called without explicit formationId. '
          'Pass formationId explicitly to avoid cross-formation progress contamination.');
      return true;
    }());
    return '';
  }

  /// Transformer les questions de l'API vers le format attendu par Flutter
  List<Map<String, dynamic>> _transformQuestions(List questions) {
    return questions.map((q) {
      final question = q as Map<String, dynamic>;

      // Transformer les options de List [{key, text}] vers Map {a: text, b: text, ...}
      final optionsData = question['options'];
      Map<String, dynamic> optionsMap = {};

      if (optionsData is List) {
        // API retourne: [{key: 'a', text: '...'}, {key: 'b', text: '...'}]
        for (var opt in optionsData) {
          if (opt is Map) {
            final key = opt['key'] as String? ?? '';
            final text = opt['text'] as String? ?? '';
            if (key.isNotEmpty) {
              optionsMap[key] = text;
            }
          }
        }
      } else if (optionsData is Map) {
        // Already in correct format
        optionsMap = Map<String, dynamic>.from(optionsData);
      }

      return {
        'id': question['id'] ?? '',
        'question_text': question['question_text'] ?? '',
        'question_type': question['question_type'] ?? 'multiple_choice',
        'options': optionsMap,
        'correct_answer': question['correct_answer'],
      };
    }).toList();
  }

  @override
  Future<Map<String, dynamic>> submitRandomQuiz(
      String type,
      String id,
      String assignmentId,
      Map<String, String> answers,
      {String? formationId}
      ) async {
    // Récupérer le student_id
    final studentId = await _getStudentId();
    final effectiveFormationId = formationId ?? _getCurrentFormationId();

    String endpoint;
    if (type == 'seance' && studentId.isNotEmpty && effectiveFormationId.isNotEmpty) {
      endpoint = ApiEndpoints.simpleQuizSubmit(id, studentId, effectiveFormationId);
    } else {
      endpoint = ApiEndpoints.assessmentSubmit(assignmentId);
    }

    // ── LOGS PRÉ-REQUÊTE ──────────────────────────────────────────────────
('📤 [SUBMIT_QUIZ] ════════════════════════════════════════════════');
('   type             = $type');
('   id (seanceId)    = $id');
('   assignmentId     = $assignmentId');
('   studentId        = $studentId');
('   effectiveFormId  = $effectiveFormationId');
('   endpoint         = $endpoint');
('   answers.count    = ${answers.length}');
('   answers          = $answers');
    if (studentId.isEmpty) {
('   ⚠️  studentId VIDE — le backend ne pourra pas identifier l\'étudiant!');
    }
    if (effectiveFormationId.isEmpty) {
('   ⚠️  formationId VIDE — utilisation endpoint fallback, pas du SimpleQuiz!');
    }
    // ──────────────────────────────────────────────────────────────────────

    final response = await _apiClient.post(
      endpoint,
      data: {
        'answers': answers,
      },
    );

    // ── LOGS POST-REQUÊTE ─────────────────────────────────────────────────
    final data = response.data;
('📥 [SUBMIT_QUIZ] Réponse HTTP ${response.statusCode}');
('   success          = ${data['success']}');
('   message          = ${data['message']}');
    if (data['data'] != null) {
      final d = data['data'] as Map<String, dynamic>;
('   score            = ${d['score']}');
('   correct_count    = ${d['correct_count']}');
('   total_questions  = ${d['total_questions']}');
('   passed           = ${d['passed']}');
('   session_completed= ${d['session_completed']}');
('   results.count    = ${(d['results'] as List?)?.length ?? (d['questions'] as List?)?.length ?? 0}');
    }
('📤 [SUBMIT_QUIZ] ════════════════════════════════════════════════');
    // ──────────────────────────────────────────────────────────────────────

    if (data['success'] != true) {
('❌ [SUBMIT_QUIZ] Échec: success=false, message=${data['message']}');
      throw Exception(data['message'] ?? 'Failed to submit quiz');
    }

    final resultData = data['data'] as Map<String, dynamic>;

    // Transformer la réponse API vers le format attendu par la page de résultats
    // Le backend retourne: score, correct_count, total_questions, passed, results (corrections)
    return {
      'score_percentage': (resultData['score'] as num?)?.toDouble()
          ?? (resultData['score_percentage'] as num?)?.toDouble()
          ?? 0.0,
      'score': (resultData['score'] as num?)?.toDouble() ?? 0.0,
      'correct_count': (resultData['correct_count'] as num?)?.toInt()
          ?? (resultData['correct_answers'] as num?)?.toInt()
          ?? 0,
      'total_questions': (resultData['total_questions'] as num?)?.toInt() ?? 0,
      'passed': resultData['passed'] as bool? ?? false,
      'session_completed': resultData['session_completed'] as bool? ?? false,
      'questions': resultData['results'] ?? resultData['questions'] ?? resultData['answers'] ?? [],
    };
  }

  @override
  Future<Map<String, dynamic>> getRandomQuizResults(String type, String id) async {
    // Use /api/quiz/{type}/{id}/results endpoint which returns full corrections
    final response = await _apiClient.get(ApiEndpoints.quizResults(type, id));

    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to get quiz results');
    }

    final resultData = data['data'] as Map<String, dynamic>;

    return {
      'score_percentage': resultData['score_percentage'] ?? resultData['score'] ?? 0,
      'correct_count': resultData['correct_count'] ?? resultData['correct_answers'] ?? 0,
      'total_questions': resultData['total_questions'] ?? 0,
      'passed': resultData['passed'] ?? false,
      'questions': resultData['questions'] ?? [],
    };
  }

  @override
  Future<Map<String, dynamic>> getQuizStats() async {
    final response = await _apiClient.get(ApiEndpoints.quizStats);

    final data = response.data;
    if (data['success'] != true) {
      return {};
    }

    return data['data'] as Map<String, dynamic>;
  }

  @override
  Future<List<Map<String, dynamic>>> getQuizHistoryList() async {
    final response = await _apiClient.get(ApiEndpoints.quizHistory);

    final data = response.data;
    if (data['success'] != true) {
      return [];
    }

    final history = data['data']['history'] as List?;
    if (history == null) return [];

    return history.map((e) => e as Map<String, dynamic>).toList();
  }
}