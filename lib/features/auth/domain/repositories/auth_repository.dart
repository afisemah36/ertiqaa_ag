import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/user.dart';
import '../../data/datasources/auth_remote_datasource.dart';

/// Auth Repository Interface - Domain layer
abstract class AuthRepository {
  /// Login with email and password
  Future<Either<Failure, User>> login({
    required String email,
    required String password,
  });

  /// Register new user
  Future<Either<Failure, User>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String? nationality,
    String? residenceCountry,
    String? birthDate,
    String? gender,
  });

  /// Logout current user
  Future<Either<Failure, void>> logout();

  /// Send password reset code
  /// Returns ForgotPasswordResult with exists flag
  Future<Either<Failure, ForgotPasswordResult>> forgotPassword({required String email});

  /// Verify reset code and get reset token
  Future<Either<Failure, String>> verifyResetCode({required String email, required String code});

  /// Reset password with token
  Future<Either<Failure, void>> resetPassword({required String token, required String password, String? email});

  /// Get current logged in user
  Future<Either<Failure, User>> getCurrentUser();

  /// Check if user is authenticated
  bool get isAuthenticated;
}
