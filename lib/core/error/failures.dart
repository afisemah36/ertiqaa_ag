/// Failure classes for the Either pattern
/// These represent domain-level errors

abstract class Failure {
  final String message;
  
  const Failure(this.message);
  
  @override
  String toString() => message;
}

class ServerFailure extends Failure {
  final int? statusCode;
  
  const ServerFailure({String message = 'Server error occurred', this.statusCode}) 
    : super(message);
}

class CacheFailure extends Failure {
  const CacheFailure({String message = 'Cache error occurred'}) : super(message);
}

class AuthFailure extends Failure {
  const AuthFailure({String message = 'Authentication failed'}) : super(message);
}

class NetworkFailure extends Failure {
  const NetworkFailure({String message = 'No internet connection'}) : super(message);
}

class ValidationFailure extends Failure {
  const ValidationFailure({String message = 'Validation error'}) : super(message);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure({String message = 'Resource not found'}) : super(message);
}

class BlockedFailure extends Failure {
  const BlockedFailure({String message = 'Account blocked'}) : super(message);
}
