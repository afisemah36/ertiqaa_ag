import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/progress_entities.dart';
import '../entities/course.dart';

abstract class ProgressRepository {
  Future<Either<Failure, List<Session>>> getSessions(String formationId);
  Future<Either<Failure, Session>> getSession(String sessionId, {String? formationId});
  Future<Either<Failure, Map<String, dynamic>>> markSessionComplete(String sessionId, String formationId); // Returns navigation info
  Future<Either<Failure, void>> updateSessionProgress(String sessionId, int position, {String? formationId});
  Future<Either<Failure, CourseProgress>> getCourseProgress(String formationId);
  Future<Either<Failure, Session?>> getLastSession(String formationId);

  Future<Either<Failure, List<Quiz>>> getQuizzes(String formationId);
  Future<Either<Failure, Quiz>> getQuiz(String quizId, {String? formationId});
  Future<Either<Failure, QuizResult>> submitQuiz(String quizId, Map<String, int> answers, int timeSpentSeconds);
  Future<Either<Failure, List<QuizResult>>> getQuizResults(String formationId);

  // New methods for courses and materials
  Future<Either<Failure, List<Course>>> getCourses(String formationId);
  Future<Either<Failure, Session?>> getTodaySession(String formationId);
  Future<Either<Failure, List<SessionMaterial>>> getSessionMaterials(String sessionId);
  Future<Either<Failure, Session?>> getNextSession(String formationId, String currentSessionId);

  // Nouveau système de quiz avec questions aléatoires
  Future<Either<Failure, Map<String, dynamic>>> getRandomQuizQuestions(String type, String id, {String? formationId});
  Future<Either<Failure, Map<String, dynamic>>> submitRandomQuiz(String type, String id, String assignmentId, Map<String, String> answers, {String? formationId});
  Future<Either<Failure, Map<String, dynamic>>> getRandomQuizResults(String type, String id);
  Future<Either<Failure, Map<String, dynamic>>> getQuizStats();
  Future<Either<Failure, List<Map<String, dynamic>>>> getQuizHistoryList();
}