import 'package:flutter/foundation.dart';

/// Session Validation Status - حالة التحقق من المقرر
enum SessionStatus {
  locked,       // مقفل - Cannot access (previous not completed)
  available,    // متاح - Can access, not started
  inProgress,   // قيد التقدم - Started but not completed
  quizPending,  // في انتظار الاختبار - Content viewed, quiz not passed
  completed,    // مكتمل - Quiz passed, session validated (content still accessible)
}

/// Session Entity
@immutable
class Session {
  final String id;
  final String formationId;
  final String? courseId;
  final String? phaseId;              // Phase this session belongs to
  final String title;
  final String? description;
  final String type; // video, pdf, exercise
  final String? content;
  final String? videoUrl;
  final int durationMinutes;
  final bool isCompleted;
  final int orderIndex;
  final int? lastPosition; // Last video position in seconds
  final DateTime? scheduledDate; // When this session is scheduled
  final bool hasMaterials; // Whether this session has additional materials
  final bool hasQuiz; // Whether this session has a quiz

  // PDF fields
  final String? pdfUrl;              // Extracted PDF URL for this session (preferred)
  final String? lessonPdfUrl;        // URL of the lesson's main PDF (fallback)
  final String? extractedPdfUrl;     // ← URL du PDF pré-extrait côté serveur (priorité max)
  final int? startPage;              // First page of this seance in lesson PDF
  final int? endPage;                // Last page of this seance in lesson PDF

  // Validation fields
  final SessionStatus status;
  final bool quizPassed;              // Has user passed session quiz?
  final double? quizScore;             // Quiz score if passed
  final DateTime? validatedAt;        // When session was validated
  final String? sessionQuizId;        // Reference to session quiz

  // Sequential validation fields
  final bool previousSessionValidated; // Is the previous session completed?
  final bool isFirstSession;           // Is this the first session (no previous)?

  // Champs de double vérification (TEST 1 + TEST 2)
  /// TEST 1 : le quiz a été envoyé (v2_student_assessments.status = 'completed')
  final bool quizSubmitted;
  /// TEST 2 : la séance est marquée complète dans v2_seance_progress
  final bool seanceCompleted;

  const Session({
    required this.id,
    required this.formationId,
    this.courseId,
    this.phaseId,
    required this.title,
    this.description,
    required this.type,
    this.content,
    this.videoUrl,
    required this.durationMinutes,
    required this.isCompleted,
    required this.orderIndex,
    this.lastPosition,
    this.scheduledDate,
    this.hasMaterials = false,
    this.hasQuiz = false,
    this.pdfUrl,
    this.lessonPdfUrl,
    this.extractedPdfUrl,
    this.startPage,
    this.endPage,
    this.status = SessionStatus.available,
    this.quizPassed = false,
    this.quizScore,
    this.validatedAt,
    this.sessionQuizId,
    this.previousSessionValidated = true,
    this.isFirstSession = false,
    this.quizSubmitted = false,
    this.seanceCompleted = false,
  });

  bool get isScheduledForToday {
    if (scheduledDate == null) return false;
    final now = DateTime.now();
    return scheduledDate!.year == now.year &&
        scheduledDate!.month == now.month &&
        scheduledDate!.day == now.day;
  }

  /// Get the best available PDF URL
  /// Priorité : extractedPdfUrl (pré-extrait) > pdfUrl > lessonPdfUrl
  String? get effectivePdfUrl => extractedPdfUrl ?? pdfUrl ?? lessonPdfUrl;

  /// Séance entièrement validée :
  ///   TEST 1 (quiz envoyé) + TEST 2 (séance complète dans seance_progress) = validée
  ///   - Sans quiz : TEST 2 suffit
  ///   - Avec quiz : TEST 1 ET TEST 2 doivent être vrais
  bool get isFullyValidated {
    if (!seanceCompleted && !isCompleted) return false;
    if (hasQuiz && !quizSubmitted) return false;
    return true;
  }

  /// Session can only be validated when:
  /// 1. Previous session is validated (or this is the first session)
  /// 2. Quiz is submitted (if quiz exists)
  bool get canValidate {
    if (!isFirstSession && !previousSessionValidated) return false;
    if (hasQuiz && !quizSubmitted) return false;
    return true;
  }

  /// Get validation requirement message in Arabic
  String? get validationRequirementMessage {
    if (!isFirstSession && !previousSessionValidated) {
      return 'يجب تأكيد المقرر السابق أولاً';
    }
    if (hasQuiz && !quizPassed) {
      return 'يجب إتمام الاختبار أولاً';
    }
    return null;
  }

  /// Whether session content is accessible (always true after completion per requirements)
  bool get isContentAccessible => status != SessionStatus.locked;

  /// Get status label in Arabic
  String get statusLabel {
    switch (status) {
      case SessionStatus.locked:
        return 'مقفل';
      case SessionStatus.available:
        return 'متاح';
      case SessionStatus.inProgress:
        return 'قيد التقدم';
      case SessionStatus.quizPending:
        return 'في انتظار الاختبار';
      case SessionStatus.completed:
        return 'مكتمل';
    }
  }

  /// Create a copy with updated fields
  Session copyWith({
    String? id,
    String? formationId,
    String? courseId,
    String? phaseId,
    String? title,
    String? description,
    String? type,
    String? content,
    String? videoUrl,
    int? durationMinutes,
    bool? isCompleted,
    int? orderIndex,
    int? lastPosition,
    DateTime? scheduledDate,
    bool? hasMaterials,
    bool? hasQuiz,
    String? pdfUrl,
    String? lessonPdfUrl,
    String? extractedPdfUrl,
    int? startPage,
    int? endPage,
    SessionStatus? status,
    bool? quizPassed,
    double? quizScore,
    DateTime? validatedAt,
    String? sessionQuizId,
    bool? previousSessionValidated,
    bool? isFirstSession,
    bool? quizSubmitted,
    bool? seanceCompleted,
  }) {
    return Session(
      id: id ?? this.id,
      formationId: formationId ?? this.formationId,
      courseId: courseId ?? this.courseId,
      phaseId: phaseId ?? this.phaseId,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      content: content ?? this.content,
      videoUrl: videoUrl ?? this.videoUrl,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      isCompleted: isCompleted ?? this.isCompleted,
      orderIndex: orderIndex ?? this.orderIndex,
      lastPosition: lastPosition ?? this.lastPosition,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      hasMaterials: hasMaterials ?? this.hasMaterials,
      hasQuiz: hasQuiz ?? this.hasQuiz,
      pdfUrl: pdfUrl ?? this.pdfUrl,
      lessonPdfUrl: lessonPdfUrl ?? this.lessonPdfUrl,
      extractedPdfUrl: extractedPdfUrl ?? this.extractedPdfUrl,
      startPage: startPage ?? this.startPage,
      endPage: endPage ?? this.endPage,
      status: status ?? this.status,
      quizPassed: quizPassed ?? this.quizPassed,
      quizScore: quizScore ?? this.quizScore,
      validatedAt: validatedAt ?? this.validatedAt,
      sessionQuizId: sessionQuizId ?? this.sessionQuizId,
      previousSessionValidated: previousSessionValidated ?? this.previousSessionValidated,
      isFirstSession: isFirstSession ?? this.isFirstSession,
      quizSubmitted: quizSubmitted ?? this.quizSubmitted,
      seanceCompleted: seanceCompleted ?? this.seanceCompleted,
    );
  }
}

/// Question Type Enum
enum QuestionType {
  mcq,        // Multiple Choice Question
  trueFalse,  // True/False question
  shortText,  // Short text answer
}

/// Quiz Question Entity - Supports MCQ, True/False, and Short Text
@immutable
class QuizQuestion {
  final String id;
  final String question;
  final QuestionType type;
  final List<String>? options; // For MCQ only, null for trueFalse and shortText
  final dynamic correctAnswer; // int for mcq, bool for trueFalse, String for shortText

  const QuizQuestion({
    required this.id,
    required this.question,
    this.type = QuestionType.mcq,
    this.options,
    required this.correctAnswer,
  });

  // Legacy constructor for backward compatibility with existing MCQ
  factory QuizQuestion.mcq({
    required String id,
    required String question,
    required List<String> options,
    required int correctAnswerIndex,
  }) {
    return QuizQuestion(
      id: id,
      question: question,
      type: QuestionType.mcq,
      options: options,
      correctAnswer: correctAnswerIndex,
    );
  }

  factory QuizQuestion.trueFalse({
    required String id,
    required String question,
    required bool correctAnswer,
  }) {
    return QuizQuestion(
      id: id,
      question: question,
      type: QuestionType.trueFalse,
      options: null,
      correctAnswer: correctAnswer,
    );
  }

  factory QuizQuestion.shortText({
    required String id,
    required String question,
    required String correctAnswer,
  }) {
    return QuizQuestion(
      id: id,
      question: question,
      type: QuestionType.shortText,
      options: null,
      correctAnswer: correctAnswer,
    );
  }

  // Check if answer is correct based on question type
  bool isAnswerCorrect(dynamic userAnswer) {
    switch (type) {
      case QuestionType.mcq:
        return userAnswer == correctAnswer;
      case QuestionType.trueFalse:
        return userAnswer == correctAnswer;
      case QuestionType.shortText:
      // Case-insensitive comparison with trimmed text
        if (userAnswer is String && correctAnswer is String) {
          return userAnswer.trim().toLowerCase() == correctAnswer.trim().toLowerCase();
        }
        return false;
    }
  }

  // Backward compatibility getter
  int get correctAnswerIndex => type == QuestionType.mcq ? correctAnswer as int : -1;
}


/// Quiz Entity
@immutable
class Quiz {
  final String id;
  final String formationId;
  final String title;
  final String? description;
  final int questionCount;
  final int timeMinutes;
  final double passingScore; // e.g., 60.0 for 60%
  final bool isCompleted;
  final double? lastScore;
  final List<QuizQuestion> questions;

  const Quiz({
    required this.id,
    required this.formationId,
    required this.title,
    this.description,
    required this.questionCount,
    required this.timeMinutes,
    required this.passingScore,
    required this.isCompleted,
    this.lastScore,
    required this.questions,
  });
}

/// Quiz Result Entity
@immutable
class QuizResult {
  final String id;
  final String quizId;
  final String quizTitle;
  final double score;
  final int correctAnswers;
  final int totalQuestions;
  final bool passed;
  final DateTime completedAt;
  final int timeSpentSeconds;
  final Map<String, dynamic>? userAnswers; // Stocké pour révision
  final List<QuizQuestionCorrection>? questions; // Questions avec corrections

  const QuizResult({
    required this.id,
    required this.quizId,
    required this.quizTitle,
    required this.score,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.passed,
    required this.completedAt,
    required this.timeSpentSeconds,
    this.userAnswers,
    this.questions,
  });
}

/// Question avec correction pour mode révision
@immutable
class QuizQuestionCorrection {
  final String id;
  final String question;
  final String type;
  final List<String>? options;
  final dynamic userAnswer;
  final dynamic correctAnswer;
  final bool isCorrect;

  const QuizQuestionCorrection({
    required this.id,
    required this.question,
    required this.type,
    this.options,
    this.userAnswer,
    required this.correctAnswer,
    required this.isCorrect,
  });

  factory QuizQuestionCorrection.fromJson(Map<String, dynamic> json) {
    // Handle options - API may return as Map {'a': 'text', 'b': 'text'} or List
    List<String>? optionsList;
    final optionsData = json['options'];
    if (optionsData is List) {
      optionsList = optionsData.map((e) => e.toString()).toList();
    } else if (optionsData is Map) {
      // Convert Map {'a': 'text', 'b': 'text'} to ordered List ['text1', 'text2', ...]
      final sortedKeys = ['a', 'b', 'c', 'd']
          .where((k) => optionsData.containsKey(k) && optionsData[k] != null)
          .toList();
      optionsList = sortedKeys.map((k) => optionsData[k].toString()).toList();
    }

    // MySQL tinyint(1) peut arriver en JSON comme int 1/0, bool true/false, ou string '1'/'0'
    final rawIsCorrect = json['is_correct'];
    final isCorrect = rawIsCorrect == true
        || rawIsCorrect == 1
        || rawIsCorrect == '1';

    return QuizQuestionCorrection(
      id: json['id']?.toString() ?? '',
      question: json['question']?.toString() ?? json['question_text']?.toString() ?? '',
      type: json['type']?.toString() ?? json['question_type']?.toString() ?? 'mcq',
      options: optionsList,
      userAnswer: json['user_answer'] ?? json['selected_answer'],
      correctAnswer: json['correct_answer'],
      isCorrect: isCorrect,
    );
  }
}

/// Course Progress Entity
@immutable
class CourseProgress {
  final String formationId;
  final int totalSessions;
  final int completedSessions;
  /// Nombre total d'étapes (séances + tests leçon/phase/niveau + examen final)
  final int totalSteps;
  /// Nombre d'étapes complétées (soumission suffit, peu importe le résultat)
  final int completedSteps;
  final double progressPercentage;
  final String? lastSessionId;
  final DateTime? lastAccessedAt;

  const CourseProgress({
    required this.formationId,
    required this.totalSessions,
    required this.completedSessions,
    int? totalSteps,
    int? completedSteps,
    required this.progressPercentage,
    this.lastSessionId,
    this.lastAccessedAt,
  })  : totalSteps = totalSteps ?? totalSessions,
        completedSteps = completedSteps ?? completedSessions;
}