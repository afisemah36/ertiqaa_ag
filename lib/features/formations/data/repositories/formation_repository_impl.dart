import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/formation.dart';
import '../../domain/repositories/formation_repository.dart';
import '../datasources/formation_remote_datasource.dart';

/// Formation Repository Implementation
class FormationRepositoryImpl implements FormationRepository {
  final FormationRemoteDataSource remoteDataSource;

  FormationRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, List<Formation>>> getFormations({String? category, String? type}) async {
    try {
      final formations = await remoteDataSource.getFormations(category: category, type: type);
      return Right(formations);
    } on AuthException {
      // Auth errors are handled by API client redirect - return empty silently
      return const Right([]);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Formation>> getFormationDetails(String id) async {
    try {
      final formation = await remoteDataSource.getFormationDetails(id);
      return Right(formation);
    } on AuthException catch (e) {
      return Left(AuthFailure(message: e.message));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Formation>>> searchFormations(String query) async {
    try {
      final formations = await remoteDataSource.searchFormations(query);
      return Right(formations);
    } on AuthException {
      return const Right([]);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> enrollInFormation(String formationId) async {
    try {
      await remoteDataSource.enrollInFormation(formationId);
      return const Right(null);
    } on AuthException catch (e) {
      return Left(AuthFailure(message: e.message));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Enrollment>>> getEnrolledFormations({String? type}) async {
    try {
      final enrollments = await remoteDataSource.getEnrolledFormations(type: type);
      return Right(enrollments);
    } on AuthException {
      // Auth errors are handled by API client redirect - return empty silently
      return const Right([]);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<String>>> getCategories() async {
    try {
      final categories = await remoteDataSource.getCategories();
      return Right(categories);
    } on AuthException {
      return const Right(['الكل']);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Review>>> getReviews(String formationId) async {
    try {
      final reviews = await remoteDataSource.getReviews(formationId);
      return Right(reviews);
    } on AuthException {
      return const Right([]);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }
}

