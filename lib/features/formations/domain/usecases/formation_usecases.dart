import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/formation.dart';
import '../repositories/formation_repository.dart';

/// Get Formations UseCase
class GetFormationsUseCase implements UseCase<List<Formation>, GetFormationsParams> {
  final FormationRepository repository;

  GetFormationsUseCase(this.repository);

  @override
  Future<Either<Failure, List<Formation>>> call(GetFormationsParams params) {
    return repository.getFormations(category: params.category, type: params.type);
  }
}

class GetFormationsParams {
  final String? category;
  final String? type;

  const GetFormationsParams({this.category, this.type});
}

/// Get Formation Details UseCase
class GetFormationDetailsUseCase implements UseCase<Formation, String> {
  final FormationRepository repository;

  GetFormationDetailsUseCase(this.repository);

  @override
  Future<Either<Failure, Formation>> call(String id) {
    return repository.getFormationDetails(id);
  }
}

/// Search Formations UseCase
class SearchFormationsUseCase implements UseCase<List<Formation>, String> {
  final FormationRepository repository;

  SearchFormationsUseCase(this.repository);

  @override
  Future<Either<Failure, List<Formation>>> call(String query) {
    return repository.searchFormations(query);
  }
}

/// Enroll in Formation UseCase
class EnrollFormationUseCase implements UseCase<void, String> {
  final FormationRepository repository;

  EnrollFormationUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String formationId) {
    return repository.enrollInFormation(formationId);
  }
}

/// Get Enrolled Formations UseCase
class GetEnrolledFormationsUseCase implements UseCase<List<Enrollment>, GetEnrolledFormationsParams> {
  final FormationRepository repository;

  GetEnrolledFormationsUseCase(this.repository);

  @override
  Future<Either<Failure, List<Enrollment>>> call(GetEnrolledFormationsParams params) {
    return repository.getEnrolledFormations(type: params.type);
  }
}

class GetEnrolledFormationsParams {
  final String? type;

  const GetEnrolledFormationsParams({this.type});
}

/// Get Categories UseCase
class GetCategoriesUseCase implements UseCase<List<String>, NoParams> {
  final FormationRepository repository;

  GetCategoriesUseCase(this.repository);

  @override
  Future<Either<Failure, List<String>>> call(NoParams params) {
    return repository.getCategories();
  }
}
