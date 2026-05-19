import '../../domain/entities/progress_entities.dart';

class SessionModel extends Session {
  const SessionModel({
    required super.id,
    required super.formationId,
    super.courseId,
    super.phaseId,
    required super.title,
    super.description,
    required super.type,
    super.content,
    super.videoUrl,
    required super.durationMinutes,
    required super.isCompleted,
    required super.orderIndex,
    super.lastPosition,
    super.scheduledDate,
    super.hasMaterials = false,
    super.hasQuiz = false,
    super.status = SessionStatus.available,
    super.quizPassed = false,
    super.quizScore,
    super.validatedAt,
    super.sessionQuizId,
    super.pdfUrl,
    super.lessonPdfUrl,
    super.extractedPdfUrl,
    super.startPage,
    super.endPage,
    super.previousSessionValidated = true,
    super.isFirstSession = false,
    super.quizSubmitted = false,
    super.seanceCompleted = false,
  });

  factory SessionModel.fromJson(Map<String, dynamic> json) {
    // Parse status string to SessionStatus enum
    SessionStatus parseStatus(String? statusStr) {
      switch (statusStr) {
        case 'locked':
          return SessionStatus.locked;
        case 'in_progress':
          return SessionStatus.inProgress;
        case 'quiz_pending':
          return SessionStatus.quizPending;
        case 'completed':
          return SessionStatus.completed;
        case 'available':
        default:
          return SessionStatus.available;
      }
    }

    // Parse validation_requirements if present (from API session details)
    final validationReq = json['validation_requirements'] as Map<String, dynamic>?;
    final previousValidated = validationReq?['previous_session_validated'] as bool? ?? true;
    final isFirst = validationReq?['is_first_session'] as bool? ?? false;
    final hasQuizFromReq = validationReq?['has_quiz'] as bool? ?? (json['has_quiz'] as bool? ?? false);
    final quizPassedFromReq = validationReq?['quiz_passed'] as bool? ?? (json['quiz_passed'] as bool? ?? false);
    final quizScoreFromReq = (validationReq?['quiz_score'] as num?)?.toDouble() ?? (json['quiz_score'] as num?)?.toDouble();

    // TEST 1 : quiz envoyé ?
    final quizSubmitted = json['quiz_submitted'] as bool? ?? false;
    // TEST 2 : séance complète dans seance_progress ?
    // Le backend retourne 'status' (v2_seance_progress.status) et/ou 'progress_status'
    final seanceCompleted = (json['seance_completed'] as bool?)
        ?? ((json['status'] == 'completed')
        || (json['progress_status'] == 'completed')
        || (json['is_completed'] as bool? ?? false));

    return SessionModel(
      id: json['id'] as String,
      formationId: json['formation_id'] as String? ?? '',
      courseId: json['course_id'] as String?,
      phaseId: json['phase_id'] as String?,
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      type: json['type'] as String? ?? 'pdf',
      content: json['content'] as String?,
      videoUrl: json['video_url'] as String?,
      durationMinutes: json['duration_minutes'] as int? ?? 0,
      isCompleted: (json['is_completed'] as bool? ?? false) || (json['status'] == 'completed'),
      orderIndex: json['order_index'] as int? ?? 0,
      lastPosition: json['last_position'] as int?,
      scheduledDate: json['scheduled_date'] != null
          ? DateTime.tryParse(json['scheduled_date'] as String)
          : null,
      hasMaterials: json['has_materials'] as bool? ?? false,
      hasQuiz: hasQuizFromReq,
      status: parseStatus(json['status'] as String?),
      quizPassed: quizPassedFromReq,
      quizScore: quizScoreFromReq,
      validatedAt: json['validated_at'] != null
          ? DateTime.tryParse(json['validated_at'] as String)
          : null,
      sessionQuizId: json['session_quiz_id'] as String?,
      // PDF fields
      pdfUrl: json['pdf_url'] as String?,
      lessonPdfUrl: json['lesson_pdf_url'] as String?,
      extractedPdfUrl: json['extracted_pdf_url'] as String?,
      startPage: json['start_page'] as int?,
      endPage: json['end_page'] as int?,
      // Sequential validation fields
      previousSessionValidated: previousValidated,
      isFirstSession: isFirst,
      // Double vérification TEST 1 + TEST 2
      quizSubmitted: quizSubmitted,
      seanceCompleted: seanceCompleted,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'formation_id': formationId,
      'course_id': courseId,
      'phase_id': phaseId,
      'title': title,
      'description': description,
      'type': type,
      'content': content,
      'video_url': videoUrl,
      'duration_minutes': durationMinutes,
      'is_completed': isCompleted,
      'order_index': orderIndex,
      'last_position': lastPosition,
      'scheduled_date': scheduledDate?.toIso8601String(),
      'has_materials': hasMaterials,
      'has_quiz': hasQuiz,
      'status': status.name,
      'quiz_passed': quizPassed,
      'quiz_score': quizScore,
      'validated_at': validatedAt?.toIso8601String(),
      'session_quiz_id': sessionQuizId,
      // PDF fields
      'pdf_url': pdfUrl,
      'lesson_pdf_url': lessonPdfUrl,
      'extracted_pdf_url': extractedPdfUrl,
      'start_page': startPage,
      'end_page': endPage,
    };
  }
}

class QuizQuestionModel extends QuizQuestion {
  const QuizQuestionModel({
    required super.id,
    required super.question,
    super.type = QuestionType.mcq,
    super.options,
    required super.correctAnswer,
  });

  // Factory for MCQ from JSON (backward compatible)
  factory QuizQuestionModel.fromJson(Map<String, dynamic> json) {
    final typeStr = json['type'] as String? ?? 'mcq';
    // Normalize snake_case from PHP (true_false, short_text) to camelCase (trueFalse, shortText)
    final normalizedType = typeStr.replaceAllMapped(
      RegExp(r'_([a-z])'),
      (m) => m.group(1)!.toUpperCase(),
    );
    final type = QuestionType.values.firstWhere(
          (t) => t.name == normalizedType,
      orElse: () => QuestionType.mcq,
    );

    return QuizQuestionModel(
      id: json['id'] as String,
      question: json['question'] as String,
      type: type,
      options: json['options'] != null
          ? List<String>.from(json['options'] as List)
          : null,
      correctAnswer: json['correct_answer'],
    );
  }

  // Legacy MCQ constructor for existing mock data
  factory QuizQuestionModel.mcq({
    required String id,
    required String question,
    required List<String> options,
    required int correctAnswerIndex,
  }) {
    return QuizQuestionModel(
      id: id,
      question: question,
      type: QuestionType.mcq,
      options: options,
      correctAnswer: correctAnswerIndex,
    );
  }

  factory QuizQuestionModel.trueFalse({
    required String id,
    required String question,
    required bool correctAnswer,
  }) {
    return QuizQuestionModel(
      id: id,
      question: question,
      type: QuestionType.trueFalse,
      options: null,
      correctAnswer: correctAnswer,
    );
  }

  factory QuizQuestionModel.shortText({
    required String id,
    required String question,
    required String correctAnswer,
  }) {
    return QuizQuestionModel(
      id: id,
      question: question,
      type: QuestionType.shortText,
      options: null,
      correctAnswer: correctAnswer,
    );
  }
}

class QuizModel extends Quiz {
  const QuizModel({
    required super.id,
    required super.formationId,
    required super.title,
    super.description,
    required super.questionCount,
    required super.timeMinutes,
    required super.passingScore,
    required super.isCompleted,
    super.lastScore,
    required super.questions,
  });

  factory QuizModel.fromJson(Map<String, dynamic> json) {
    final questionsJson = json['questions'] as List? ?? [];
    return QuizModel(
      id: json['id'] as String,
      formationId: json['formation_id'] as String? ?? '',
      title: json['title'] as String,
      description: json['description'] as String?,
      questionCount: json['question_count'] as int? ?? questionsJson.length,
      timeMinutes: json['time_minutes'] as int? ?? 10,
      passingScore: (json['passing_score'] as num?)?.toDouble() ?? 60.0,
      isCompleted: json['is_completed'] as bool? ?? false,
      lastScore: (json['last_score'] as num?)?.toDouble(),
      questions: questionsJson
          .map((q) => QuizQuestionModel.fromJson(q as Map<String, dynamic>))
          .toList(),
    );
  }
}

class QuizResultModel extends QuizResult {
  const QuizResultModel({
    required super.id,
    required super.quizId,
    required super.quizTitle,
    required super.score,
    required super.correctAnswers,
    required super.totalQuestions,
    required super.passed,
    required super.completedAt,
    required super.timeSpentSeconds,
    super.userAnswers,
    super.questions,
  });

  factory QuizResultModel.fromJson(Map<String, dynamic> json) {
    final questionsJson = json['questions'] as List?;

    return QuizResultModel(
      id: json['id']?.toString() ?? '',
      quizId: json['quiz_id']?.toString() ?? '',
      quizTitle: json['quiz_title']?.toString() ?? '',
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
      correctAnswers: json['correct_answers'] as int? ?? 0,
      totalQuestions: json['total_questions'] as int? ?? 0,
      passed: json['passed'] as bool? ?? false,
      completedAt: json['completed_at'] != null
          ? DateTime.tryParse(json['completed_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      timeSpentSeconds: json['time_spent_seconds'] as int? ?? 0,
      userAnswers: json['user_answers'] as Map<String, dynamic>?,
      questions: questionsJson
          ?.map((q) => QuizQuestionCorrection.fromJson(q as Map<String, dynamic>))
          .toList(),
    );
  }
}

class CourseProgressModel extends CourseProgress {
  const CourseProgressModel({
    required super.formationId,
    required super.totalSessions,
    required super.completedSessions,
    super.totalSteps,
    super.completedSteps,
    required super.progressPercentage,
    super.lastSessionId,
    super.lastAccessedAt,
  });

  factory CourseProgressModel.fromJson(Map<String, dynamic> json) {
    final rawProgress = (json['progress_percentage'] as num?)?.toDouble()
        ?? (json['progress'] as num?)?.toDouble()
        ?? 0.0;
    final totalSteps = json['total_steps'] as int?;
    final completedSteps = json['completed_steps'] as int?;
    return CourseProgressModel(
      formationId: json['formation_id'] as String? ?? '',
      totalSessions: json['total_sessions'] as int? ?? 0,
      completedSessions: json['completed_sessions'] as int? ?? 0,
      totalSteps: totalSteps,
      completedSteps: completedSteps,
      progressPercentage: rawProgress.clamp(0.0, 100.0),
      lastSessionId: json['last_session_id'] as String?,
      lastAccessedAt: json['last_accessed_at'] != null
          ? DateTime.tryParse(json['last_accessed_at'] as String)
          : null,
    );
  }
}