/// Named routes for the application
class AppRoutes {
  AppRoutes._();

  // Auth
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String verifyResetCode = '/verify-reset-code';
  static const String resetPassword = '/reset-password';

  // Main
  static const String home = '/home';
  static const String dashboard = '/dashboard';
  static const String calendar = '/calendar';

  // Profile
  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';
  static const String performance = '/profile/performance';
  static const String formationStats = '/profile/formation-stats/:id';

  // Formations
  static const String formations = '/formations';
  static const String formationDetails = '/formations/:id';
  static const String formationPreview = '/formations/:id/preview'; // Preview for non-enrolled visitors
  static const String enrolledFormations = '/enrolled-formations';
  static const String myFormationDetails = '/my-formations/:id';

  // Courses
  static const String courses = '/formations/:formationId/courses';

  // Sessions & Progress
  static const String sessions = '/formations/:formationId/sessions';
  static const String sessionDetail = '/sessions/:id';
  static const String todaysCourse = '/my-formations/:formationId/today';
  static const String quiz = '/quizzes/:id';
  static const String quizResult = '/quizzes/:id/result';
  static const String quizReview = '/quizzes/:id/review';

  // Certificates
  static const String certificates = '/certificates';
  static const String certificateDetail = '/certificates/:id';

  // Notifications
  static const String notifications = '/notifications';
  static const String notificationDetail = '/notifications/detail';

  // Support
  static const String support = '/support';
  static const String chat = '/chat/:recipientId';
  static const String announcements = '/announcements';

  // Settings
  static const String settings = '/settings';

  // Exams
  static const String exams = '/exams';
  static const String examDetail = '/exams/:id';
  static const String examResult = '/exams/:id/result';

  // Session Exercises
  static const String sessionExercises = '/sessions/:sessionId/exercises';
  
  // Test Introduction
  static const String testIntro = '/tests/:id/intro';
  
  // Random Quiz (nouveau système)
  static const String randomQuiz = '/random-quiz/:type/:id';
  static const String randomQuizResults = '/random-quiz-results/:type/:id';
  
  // Media Viewers
  static const String videoPlayer = '/video-player';
  static const String pdfViewer = '/pdf-viewer';
  static const String audioPlayer = '/audio-player';
  
  // Formation Calendar
  static const String formationCalendar = '/formations/:id/calendar';
  
  // Formation Plan (calendrier avec liste des éléments)
  static const String formationPlan = '/formations/:id/plan';
  
  // Formation Tests List
  static const String formationTests = '/formations/:id/tests';
}

