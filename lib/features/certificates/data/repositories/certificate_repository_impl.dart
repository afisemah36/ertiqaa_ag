import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/certificate.dart';
import '../../domain/repositories/certificate_repository.dart';
import '../datasources/certificate_remote_datasource.dart';

class CertificateRepositoryImpl implements CertificateRepository {
  final CertificateRemoteDataSource remoteDataSource;
  CertificateRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, List<Certificate>>> getCertificates() async {
    try {
      final certs = await remoteDataSource.getCertificates();
      return Right(certs);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Certificate>> generateCertificate(String formationId) async {
    try {
      final cert = await remoteDataSource.generateCertificate(formationId);
      return Right(cert);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }
}
