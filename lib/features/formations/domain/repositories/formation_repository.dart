import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/formation.dart';

/// Formation Repository Interface
abstract class FormationRepository {
  Future<Either<Failure, List<Formation>>> getFormations({String? category, String? type});
  Future<Either<Failure, Formation>> getFormationDetails(String id);
  Future<Either<Failure, List<Formation>>> searchFormations(String query);
  Future<Either<Failure, void>> enrollInFormation(String formationId);
  Future<Either<Failure, List<Enrollment>>> getEnrolledFormations({String? type});
  Future<Either<Failure, List<String>>> getCategories();
  Future<Either<Failure, List<Review>>> getReviews(String formationId);
}
