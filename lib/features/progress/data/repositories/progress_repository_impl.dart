import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/progress_entities.dart';
import '../../domain/entities/course.dart';
import '../../domain/repositories/progress_repository.dart';
import '../datasources/progress_remote_datasource.dart';

class ProgressRepositoryImpl implements ProgressRepository {
  final ProgressRemoteDataSource remoteDataSource;
  ProgressRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, List<Session>>> getSessions(String formationId) async {
    try {
      final sessions = await remoteDataSource.getSessions(formationId);
      return Right(sessions);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Session>> getSession(String sessionId, {String? formationId}) async {
    try {
      final session = await remoteDataSource.getSession(sessionId, formationId: formationId);
      return Right(session);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> markSessionComplete(String sessionId, String formationId) async {
    try {
      final navigationData = await remoteDataSource.markSessionComplete(sessionId, formationId);
      return Right(navigationData);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateSessionProgress(
      String sessionId,
      int position, {
        String? formationId,
      }) async {
    try {
      // ✅ FIX: passer formationId pour isoler la progression par enrollment
      await remoteDataSource.updateSessionProgress(
        sessionId,
        position,
        formationId: formationId,
      );
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, CourseProgress>> getCourseProgress(String formationId) async {
    try {
      final progress = await remoteDataSource.getCourseProgress(formationId);
      return Right(progress);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Session?>> getLastSession(String formationId) async {
    try {
      final session = await remoteDataSource.getLastSession(formationId);
      return Right(session);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Quiz>>> getQuizzes(String formationId) async {
    try {
      final quizzes = await remoteDataSource.getQuizzes(formationId);
      return Right(quizzes);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Quiz>> getQuiz(String quizId, {String? formationId}) async {
    try {
      final quiz = await remoteDataSource.getQuiz(quizId, formationId: formationId);
      return Right(quiz);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, QuizResult>> submitQuiz(String quizId, Map<String, int> answers, int timeSpentSeconds) async {
    try {
      final result = await remoteDataSource.submitQuiz(quizId, answers, timeSpentSeconds);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<QuizResult>>> getQuizResults(String formationId) async {
    try {
      final results = await remoteDataSource.getQuizResults(formationId);
      return Right(results);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  // New methods for courses and materials

  @override
  Future<Either<Failure, List<Course>>> getCourses(String formationId) async {
    try {
      final courses = await remoteDataSource.getCourses(formationId);
      return Right(courses);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Session?>> getTodaySession(String formationId) async {
    try {
      final session = await remoteDataSource.getTodaySession(formationId);
      return Right(session);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<SessionMaterial>>> getSessionMaterials(String sessionId) async {
    try {
      final materials = await remoteDataSource.getSessionMaterials(sessionId);
      return Right(materials);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Session?>> getNextSession(String formationId, String currentSessionId) async {
    try {
      final nextSession = await remoteDataSource.getNextSession(formationId, currentSessionId);
      return Right(nextSession);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  // Nouveau système de quiz avec questions aléatoires

  @override
  Future<Either<Failure, Map<String, dynamic>>> getRandomQuizQuestions(String type, String id, {String? formationId}) async {
    try {
      final data = await remoteDataSource.getRandomQuizQuestions(type, id, formationId: formationId);
      return Right(data);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> submitRandomQuiz(
      String type,
      String id,
      String assignmentId,
      Map<String, String> answers, {
        String? formationId,
      }) async {
    try {
      final data = await remoteDataSource.submitRandomQuiz(type, id, assignmentId, answers, formationId: formationId);
      return Right(data);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getRandomQuizResults(String type, String id) async {
    try {
      final data = await remoteDataSource.getRandomQuizResults(type, id);
      return Right(data);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getQuizStats() async {
    try {
      final data = await remoteDataSource.getQuizStats();
      return Right(data);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getQuizHistoryList() async {
    try {
      final data = await remoteDataSource.getQuizHistoryList();
      return Right(data);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }
}