import 'package:get/get.dart';
import '../routes/app_routes.dart';

/// Helper class for session navigation
/// Handles routing to the correct page based on session type
class SessionNavigationHelper {
  SessionNavigationHelper._();

  /// Test types that should navigate to TestIntroPage
  static const List<String> _testTypes = [
    'exercise',
    'quiz',
    'session_quiz',
    'lesson_test',
    'phase_test',
    'level_test',
    'final_test',
  ];

  /// Check if the session type is a test type
  static bool isTestType(String type) {
    return _testTypes.contains(type);
  }

  /// Navigate to the appropriate page based on session type
  /// [sessionId] - The ID of the session
  /// [sessionType] - The type of the session (video, pdf, exercise, quiz, etc.)
  /// [formationId] - Optional formation ID for quiz status isolation
  /// [useReplacement] - If true, uses offNamed instead of toNamed
  static void navigateToSession({
    required String sessionId,
    required String sessionType,
    String? formationId,
    bool useReplacement = false,
  }) {
    final String route;

    if (isTestType(sessionType)) {
      // Navigate to test introduction page for test types
      route = AppRoutes.testIntro.replaceFirst(':id', sessionId);
    } else {
      // Navigate to session detail page for regular content
      route = AppRoutes.sessionDetail.replaceFirst(':id', sessionId);
    }

    final parameters = (formationId != null && formationId.isNotEmpty)
        ? {'formationId': formationId}
        : null;

    if (useReplacement) {
      Get.offNamed(route, parameters: parameters);
    } else {
      Get.toNamed(route, parameters: parameters);
    }
  }

  /// Navigate to session detail page directly
  static void navigateToSessionDetail(String sessionId, {String? formationId, bool useReplacement = false}) {
    final route = AppRoutes.sessionDetail.replaceFirst(':id', sessionId);
    final parameters = (formationId != null && formationId.isNotEmpty)
        ? {'formationId': formationId}
        : null;
    if (useReplacement) {
      Get.offNamed(route, parameters: parameters);
    } else {
      Get.toNamed(route, parameters: parameters);
    }
  }

  /// Navigate to test intro page directly
  static void navigateToTestIntro(String testId, {String? formationId, bool useReplacement = false}) {
    final route = AppRoutes.testIntro.replaceFirst(':id', testId);
    final parameters = (formationId != null && formationId.isNotEmpty)
        ? {'formationId': formationId}
        : null;
    if (useReplacement) {
      Get.offNamed(route, parameters: parameters);
    } else {
      Get.toNamed(route, parameters: parameters);
    }
  }
}
