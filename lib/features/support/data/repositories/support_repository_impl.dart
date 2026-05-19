import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/support_entities.dart';
import '../../domain/repositories/support_repository.dart';
import '../datasources/support_remote_datasource.dart';

class SupportRepositoryImpl implements SupportRepository {
  final SupportRemoteDataSource remoteDataSource;
  SupportRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, List<Message>>> getMessages(String recipientId) async {
    try {
      final messages = await remoteDataSource.getMessages(recipientId);
      return Right(messages);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> sendMessage(String recipientId, String content) async {
    try {
      await remoteDataSource.sendMessage(recipientId, content);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Announcement>>> getAnnouncements() async {
    try {
      final announcements = await remoteDataSource.getAnnouncements();
      return Right(announcements);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }
}
