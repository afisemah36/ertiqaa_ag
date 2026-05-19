import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/certificate.dart';

abstract class CertificateRepository {
  Future<Either<Failure, List<Certificate>>> getCertificates();
  Future<Either<Failure, Certificate>> generateCertificate(String formationId);
}
