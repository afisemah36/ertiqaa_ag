import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/user.dart';
import '../repositories/auth_repository.dart';

/// Register UseCase
class RegisterUseCase implements UseCase<User, RegisterParams> {
  final AuthRepository repository;

  RegisterUseCase(this.repository);

  @override
  Future<Either<Failure, User>> call(RegisterParams params) {
    return repository.register(
      name: params.name,
      email: params.email,
      password: params.password,
      phone: params.phone,
      nationality: params.nationality,
      residenceCountry: params.residenceCountry,
      birthDate: params.birthDate,
      gender: params.gender,
    );
  }
}

class RegisterParams {
  final String name;
  final String email;
  final String password;
  final String? phone;
  final String? nationality;
  final String? residenceCountry;
  final String? birthDate;
  final String? gender;

  const RegisterParams({
    required this.name,
    required this.email,
    required this.password,
    this.phone,
    this.nationality,
    this.residenceCountry,
    this.birthDate,
    this.gender,
  });
}
