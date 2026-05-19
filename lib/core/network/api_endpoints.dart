/// API Endpoints - Mapped to PHP Backend

class ApiEndpoints {
  ApiEndpoints._();

  // Auth
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String logout = '/auth/logout';
  static const String forgotPassword = '/auth/forgot-password';
  static const String verifyResetCode = '/auth/verify-reset-code';
  static const String resetPassword = '/auth/reset-password';
  static const String changePassword = '/auth/change-password';
  static const String refreshToken = '/auth/refresh-token';
  static const String verifyEmail = '/auth/verify-email';
  static const String authCheck = '/auth/check';

  // Profile
  static const String profile = '/profile';
  static const String updateProfile = '/profile/update';

  // Formations
  static const String formations = '/formations';
  static String formationDetails(String id) => '/formations/$id';
  static String formationSessions(String id) => '/formations/$id/sessions';
  static String formationCourses(String id) => '/formations/$id/courses';
  static String formationPhases(String id) => '/formations/$id/phases';
  static String formationProgress(String id) => '/formations/$id/progress';
  static String formationTests(String id) => '/formations/$id/tests';
  static String formationReviews(String id) => '/formations/$id/reviews';
  static String formationCalendar(String id) => '/formations/$id/calendar';
  static const String enrolledFormations = '/formations/enrolled';
  static String enroll(String id) => '/formations/$id/enroll';
  static String unenroll(String id) => '/formations/$id/enroll';
  // Public endpoints for formation preview (no auth required)
  static String formationPublicSessions(String id) => '/formations/$id/public-sessions';
  static String formationPublicCourses(String id) => '/formations/$id/public-courses';
  static String formationPlanning(String id) => '/formations/$id/planning';

  // Séances (Nouvelle structure v2)
  static String seanceDetails(String id, {String? formationId}) => 
    '/seances/$id${formationId != null ? '?formation_id=$formationId' : ''}';
  static String seanceMaterials(String id) => '/seances/$id/materials';
  static String seanceQuiz(String id)      => '/seances/$id/quiz';
  static String seancePdf(String id)       => '/seances/$id/pdf';
  static String submitSeanceQuiz(String id) => '/seances/$id/submit-quiz';
  static String seanceProgress(String id) => '/seances/$id/progress';

  // Sessions (Legacy - pour compatibilité)
  static String sessionDetails(String id, {String? formationId}) => 
    '/sessions/$id${formationId != null ? '?formation_id=$formationId' : ''}';
  static String startSession(String id, {String? formationId}) => 
    '/sessions/$id/start${formationId != null ? '?formation_id=$formationId' : ''}';
  static String completeSession(String id) => '/sessions/$id/complete';
  static String sessionMaterials(String id) => '/sessions/$id/materials';
  static String sessionQuiz(String id) => '/sessions/$id/quiz';
  static String submitQuiz(String id) => '/sessions/$id/quiz/submit';

  // Courses
  static String courseDetails(String id) => '/courses/$id';
  static String courseSessions(String id) => '/courses/$id/sessions';

  // Phases
  static String phaseDetails(String id) => '/phases/$id';
  static String phaseSessions(String id) => '/phases/$id/sessions';
  static String phaseTest(String id) => '/phases/$id/test';

  // Tests
  static String testDetails(String id) => '/tests/$id';
  static String submitTest(String id) => '/tests/$id/submit';

  // Quiz avec questions aléatoires (ancien système - pour compatibilité)
  static String quizQuestions(String type, String id) => '/quiz/$type/$id/questions';
  static String submitQuizAnswers(String type, String id) => '/quiz/$type/$id/submit';
  static String quizResults(String type, String id) => '/quiz/$type/$id/results';
  static const String quizStats = '/quiz/stats';
  static const String quizHistory = '/quiz/history';

  // Évaluations - Nouveau système unifié (Quiz Séance, Test Phase, Test Niveau, Examen Final)
  static String assessmentSeance(String id) => '/assessments/seance/$id';
  static String assessmentPhase(String id, {String? formationId}) =>
      formationId != null && formationId.isNotEmpty
          ? '/assessments/phase/$id?formation_id=$formationId'
          : '/assessments/phase/$id';
  static String assessmentLevel(String id, {String? formationId}) =>
      formationId != null && formationId.isNotEmpty
          ? '/assessments/level/$id?formation_id=$formationId'
          : '/assessments/level/$id';
  static String assessmentFinalExam(String formationId) => '/assessments/formation/$formationId/final';
  static String assessmentLesson(String lessonId, {String? formationId}) =>
      formationId != null && formationId.isNotEmpty
          ? '/assessments/lesson/$lessonId?formation_id=$formationId'
          : '/assessments/lesson/$lessonId';
  static String assessmentSubmitAnswer(String assessmentId) => '/assessments/$assessmentId/answer';
  static String assessmentSubmit(String assessmentId) => '/assessments/$assessmentId/submit';
  static String assessmentResult(String assessmentId) => '/assessments/$assessmentId/result';
  static const String assessmentHistory = '/assessments/history';

  // API Quiz Simple - avec student_id et formation_id en query param
  static String simpleQuizSeance(String seanceId, String studentId, String formationId) => '/quiz/seance/$seanceId?student_id=$studentId&formation_id=$formationId';
  static String simpleQuizSubmit(String seanceId, String studentId, String formationId) => '/quiz/seance/$seanceId/submit?student_id=$studentId&formation_id=$formationId';

  // Materials
  static String materialDetails(String id) => '/materials/$id';
  static String viewMaterial(String id) => '/materials/$id/view';
  static String downloadMaterial(String id) => '/materials/$id/download';

  // Progress
  static const String progress = '/progress';
  static String progressFormation(String id) => '/progress/formation/$id';
  static const String progressHistory = '/progress/history';
  static String updatePosition(String id) => '/progress/session/$id/position';

  // Dashboard
  static const String dashboard = '/dashboard';
  static const String todaySession = '/dashboard/today-session';

  // Calendar
  static const String calendar = '/calendar';
  static const String calendarToday = '/calendar/today';
  static const String calendarWeek = '/calendar/week';

  // Search
  static const String search = '/search';
  static const String searchFormations = '/search/formations';
  static const String searchCategories = '/search/categories';
  static const String searchSuggestions = '/search/suggestions';

  // Certificates
  static const String certificates = '/certificates';
  static String certificateDetails(String id) => '/certificates/$id';
  static String verifyCertificate(String number) => '/certificates/verify/$number';
  static String downloadCertificate(String id) => '/certificates/$id/download';

  // Notifications
  static const String notifications = '/notifications';
  static const String unreadCount = '/notifications/unread-count';
  static String markNotificationRead(String id) => '/notifications/$id/read';
  static const String markAllNotificationsRead = '/notifications/read-all';
  static String deleteNotification(String id) => '/notifications/$id';

  // Missed Sessions Status
  static const String missedSessionsStatus = '/missed-sessions/status';

  // Reviews
  static const String myReviews = '/reviews/my';
  static String deleteReview(String id) => '/reviews/$id';

  // Teachers
  static const String teachers = '/teachers';
  static String teacherDetails(String id) => '/teachers/$id';
  static String teacherFormations(String id) => '/teachers/$id/formations';

  // Support
  static const String contactSettings = '/settings/contact';
  static const String supportMessages = '/support/messages';
  static const String sendSupportMessage = '/support/messages';
  static const String announcements = '/support/announcements';
}
