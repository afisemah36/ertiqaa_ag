import 'package:dartz/dartz.dart';
import '../error/failures.dart';

/// Generic UseCase interface
/// 
/// Type: Return type of the use case
/// Params: Parameters required by the use case
abstract class UseCase<Type, Params> {
  Future<Either<Failure, Type>> call(Params params);
}

/// Use this when your use case doesn't need any parameters
class NoParams {
  const NoParams();
}
