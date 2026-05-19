import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/profile.dart';
import '../repositories/profile_repository.dart';

class GetProfileUseCase implements UseCase<Profile, NoParams> {
  final ProfileRepository repository;
  GetProfileUseCase(this.repository);

  @override
  Future<Either<Failure, Profile>> call(NoParams params) {
    return repository.getProfile();
  }
}

class UpdateProfileUseCase implements UseCase<Profile, UpdateProfileParams> {
  final ProfileRepository repository;
  UpdateProfileUseCase(this.repository);

  @override
  Future<Either<Failure, Profile>> call(UpdateProfileParams params) {
    return repository.updateProfile(name: params.name, phone: params.phone);
  }
}

class UpdateProfileParams {
  final String name;
  final String? phone;
  const UpdateProfileParams({required this.name, this.phone});
}

class UploadAvatarUseCase implements UseCase<String, String> {
  final ProfileRepository repository;
  UploadAvatarUseCase(this.repository);

  @override
  Future<Either<Failure, String>> call(String filePath) {
    return repository.uploadAvatar(filePath);
  }
}
