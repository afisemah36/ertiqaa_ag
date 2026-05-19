import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/support_entities.dart';

abstract class SupportRepository {
  Future<Either<Failure, List<Message>>> getMessages(String recipientId);
  Future<Either<Failure, void>> sendMessage(String recipientId, String content);
  Future<Either<Failure, List<Announcement>>> getAnnouncements();
}
