import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/user_model.dart';

/// Auth Repository Implementation
/// (Simplified version without JWT tokens - uses student_id)
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, User>> login({
    required String email,
    required String password,
  }) async {
    try {
      final result = await remoteDataSource.login(
        email: email,
        password: password,
      );

      final user = UserModel.fromJson(result['user'] as Map<String, dynamic>);
      
      // Cache student ID and user
      await localDataSource.cacheStudentId(result['student_id'] as String);
      await localDataSource.cacheUser(user);

      return Right(user);
    } on AccountBlockedException catch (e) {
      return Left(BlockedFailure(message: e.message));
    } on AuthException catch (e) {
      return Left(AuthFailure(message: e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message));
    } catch (e) {
      return Left(AuthFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, User>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String? nationality,
    String? residenceCountry,
    String? birthDate,
    String? gender,
  }) async {
    try {
      final result = await remoteDataSource.register(
        name: name,
        email: email,
        password: password,
        phone: phone,
        nationality: nationality,
        residenceCountry: residenceCountry,
        birthDate: birthDate,
        gender: gender,
      );

      final user = UserModel.fromJson(result['user'] as Map<String, dynamic>);
      
      // Cache student ID and user
      await localDataSource.cacheStudentId(result['student_id'] as String);
      await localDataSource.cacheUser(user);

      return Right(user);
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      await remoteDataSource.logout();
      await localDataSource.clearCache();
      return const Right(null);
    } catch (e) {
      // Even if remote fails, clear local cache
      await localDataSource.clearCache();
      return const Right(null);
    }
  }

  @override
  Future<Either<Failure, ForgotPasswordResult>> forgotPassword({required String email}) async {
    try {
      final result = await remoteDataSource.forgotPassword(email: email);
      return Right(result);
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> verifyResetCode({required String email, required String code}) async {
    try {
      final resetToken = await remoteDataSource.verifyResetCode(email: email, code: code);
      return Right(resetToken);
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> resetPassword({required String token, required String password, String? email}) async {
    try {
      await remoteDataSource.resetPassword(token: token, password: password, email: email);
      return const Right(null);
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, User>> getCurrentUser() async {
    try {
      final user = await localDataSource.getCachedUser();
      if (user != null) {
        return Right(user);
      }
      return const Left(AuthFailure(message: 'No user logged in'));
    } on CacheException catch (e) {
      return Left(CacheFailure(message: e.message));
    }
  }

  @override
  bool get isAuthenticated => localDataSource.getStudentId() != null;
}

