import 'package:get/get.dart';
import 'app_routes.dart';
import '../middleware/auth_middleware.dart';

// Auth
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/verify_code_page.dart';
import '../../features/auth/presentation/pages/reset_password_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/auth/presentation/bindings/auth_binding.dart';

// Dashboard
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/dashboard/presentation/bindings/dashboard_binding.dart';

// Profile
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/profile/presentation/pages/performance_page.dart';
import '../../features/profile/presentation/pages/formation_stats_page.dart';
import '../../features/profile/presentation/bindings/profile_binding.dart';

// Formations
import '../../features/formations/presentation/pages/formations_page.dart';
import '../../features/formations/presentation/pages/formation_details_page.dart';
import '../../features/formations/presentation/pages/enrolled_formations_page.dart';
import '../../features/formations/presentation/pages/my_formation_details_page.dart';
import '../../features/formations/presentation/pages/formation_preview_page.dart';
import '../../features/formations/presentation/pages/formation_calendar_page.dart';
import '../../features/formations/presentation/pages/formation_tests_page.dart';
import '../../features/formations/presentation/bindings/formations_binding.dart';

// Progress
import '../../features/progress/presentation/pages/sessions_page.dart';
import '../../features/progress/presentation/pages/session_detail_page.dart';
import '../../features/progress/presentation/pages/session_exercises_page.dart';
import '../../features/progress/presentation/pages/test_intro_page.dart';
import '../../features/progress/presentation/pages/todays_course_page.dart';
import '../../features/progress/presentation/pages/quiz_page.dart';
import '../../features/progress/presentation/pages/quiz_result_page.dart';
import '../../features/progress/presentation/pages/video_player_page.dart';
import '../../features/progress/presentation/pages/pdf_viewer_page.dart';
import '../../features/progress/presentation/pages/audio_player_page.dart';
import '../../features/progress/presentation/pages/quiz_review_page.dart';
import '../../features/progress/presentation/pages/random_quiz_page.dart';
import '../../features/progress/presentation/pages/random_quiz_results_page.dart';
import '../../features/progress/presentation/bindings/progress_binding.dart';

// Calendar
import '../../features/dashboard/presentation/pages/calendar_page.dart';

// Certificates
import '../../features/certificates/presentation/pages/certificates_page.dart';
import '../../features/certificates/presentation/pages/certificate_detail_page.dart';
import '../../features/certificates/presentation/bindings/certificates_binding.dart';

// Notifications
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/notifications/presentation/pages/notification_detail_page.dart';
import '../../features/notifications/presentation/bindings/notifications_binding.dart';

// Support
import '../../features/support/presentation/pages/support_page.dart';
import '../../features/support/presentation/pages/chat_page.dart';
import '../../features/support/presentation/pages/announcements_page.dart';
import '../../features/support/presentation/bindings/support_binding.dart';

// Settings
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/settings/presentation/bindings/settings_binding.dart';

// Home
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/home/presentation/bindings/home_binding.dart';

/// GetX Pages configuration
class AppPages {
  AppPages._();

  static final pages = [
    // Splash
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashPage(),
      binding: AuthBinding(),
    ),

    // Auth
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginPage(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const RegisterPage(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.forgotPassword,
      page: () => const ForgotPasswordPage(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.verifyResetCode,
      page: () => const VerifyCodePage(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.resetPassword,
      page: () => const ResetPasswordPage(),
      binding: AuthBinding(),
    ),

    // Home (with bottom navigation)
    GetPage(
      name: AppRoutes.home,
      page: () => const HomePage(),
      binding: HomeBinding(),
      middlewares: [AuthMiddleware()],
    ),

    // Dashboard
    GetPage(
      name: AppRoutes.dashboard,
      page: () => DashboardPage(),
      binding: DashboardBinding(),
      middlewares: [AuthMiddleware()],
    ),

    // Profile
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfilePage(),
      binding: ProfileBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.editProfile,
      page: () => const EditProfilePage(),
      binding: ProfileBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.performance,
      page: () => const PerformancePage(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.formationStats,
      page: () => const FormationStatsPage(),
      middlewares: [AuthMiddleware()],
    ),

    // Formations
    GetPage(
      name: AppRoutes.formations,
      page: () => FormationsPage(),
      binding: FormationsBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.formationDetails,
      page: () => const FormationDetailsPage(),
      binding: FormationsBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.enrolledFormations,
      page: () => const EnrolledFormationsPage(),
      binding: FormationsBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.myFormationDetails,
      page: () => const MyFormationDetailsPage(),
      bindings: [FormationsBinding(), ProgressBinding()],
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.formationPreview,
      page: () => const FormationPreviewPage(),
      bindings: [FormationsBinding(), ProgressBinding()],
      middlewares: [AuthMiddleware()],
    ),

    // Sessions & Progress
    GetPage(
      name: AppRoutes.sessions,
      page: () => const SessionsPage(),
      binding: ProgressBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.sessionDetail,
      page: () => const SessionDetailPage(),
      binding: ProgressBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.todaysCourse,
      page: () => const SessionDetailPage(),
      bindings: [FormationsBinding(), ProgressBinding()],
      middlewares: [AuthMiddleware()],
    ),

    GetPage(
      name: AppRoutes.quiz,
      page: () => const QuizPage(),
      binding: ProgressBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.quizResult,
      page: () => const QuizResultPage(),
      binding: ProgressBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.quizReview,
      page: () => const QuizReviewPage(),
      binding: ProgressBinding(),
      middlewares: [AuthMiddleware()],
    ),

    // Certificates
    GetPage(
      name: AppRoutes.certificates,
      page: () => const CertificatesPage(),
      binding: CertificatesBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.certificateDetail,
      page: () => const CertificateDetailPage(),
      binding: CertificatesBinding(),
      middlewares: [AuthMiddleware()],
    ),

    // Notifications
    GetPage(
      name: AppRoutes.notifications,
      page: () => const NotificationsPage(),
      binding: NotificationsBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.notificationDetail,
      page: () => const NotificationDetailPage(),
      middlewares: [AuthMiddleware()],
    ),

    // Support
    GetPage(
      name: AppRoutes.support,
      page: () => const SupportPage(),
      binding: SupportBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.chat,
      page: () => const ChatPage(),
      binding: SupportBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.announcements,
      page: () => const AnnouncementsPage(),
      binding: SupportBinding(),
      middlewares: [AuthMiddleware()],
    ),

    // Settings
    GetPage(
      name: AppRoutes.settings,
      page: () => const SettingsPage(),
      binding: SettingsBinding(),
      middlewares: [AuthMiddleware()],
    ),

    // Calendar
    GetPage(
      name: AppRoutes.calendar,
      page: () => const CalendarPage(),
      bindings: [DashboardBinding(), ProgressBinding()],
      middlewares: [AuthMiddleware()],
    ),

    // Session Exercises
    GetPage(
      name: AppRoutes.sessionExercises,
      page: () => const SessionExercisesPage(),
      binding: ProgressBinding(),
      middlewares: [AuthMiddleware()],
    ),

    // Test Introduction Page
    GetPage(
      name: AppRoutes.testIntro,
      page: () => const TestIntroPage(),
      binding: ProgressBinding(),
      middlewares: [AuthMiddleware()],
    ),

    GetPage(
      name: AppRoutes.randomQuiz,
      page: () => const RandomQuizPage(),
      binding: ProgressBinding(),
      middlewares: [AuthMiddleware()],
    ),

    GetPage(
      name: AppRoutes.randomQuizResults,
      page: () => const RandomQuizResultsPage(),
      binding: ProgressBinding(),
      middlewares: [AuthMiddleware()],
    ),

    // Exams - Uses Quiz flow for now
    GetPage(
      name: AppRoutes.exams,
      page: () => const QuizPage(),
      binding: ProgressBinding(),
      middlewares: [AuthMiddleware()],
    ),

    // Media Viewers (protected - display authenticated content)
    GetPage(
      name: AppRoutes.videoPlayer,
      page: () => const VideoPlayerPage(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.pdfViewer,
      page: () => const PdfViewerPage(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.audioPlayer,
      page: () => const AudioPlayerPage(),
      middlewares: [AuthMiddleware()],
    ),
    
    // Formation Calendar
    GetPage(
      name: AppRoutes.formationCalendar,
      page: () => const FormationCalendarPage(),
      bindings: [FormationsBinding(), ProgressBinding()],
      middlewares: [AuthMiddleware()],
    ),
    
    // Formation Plan (uses Calendar page with different view)
    GetPage(
      name: AppRoutes.formationPlan,
      page: () => const FormationCalendarPage(),
      bindings: [FormationsBinding(), ProgressBinding()],
      middlewares: [AuthMiddleware()],
    ),
    
    // Formation Tests List
    GetPage(
      name: AppRoutes.formationTests,
      page: () => const FormationTestsPage(),
      bindings: [FormationsBinding(), ProgressBinding()],
      middlewares: [AuthMiddleware()],
    ),
  ];
}
