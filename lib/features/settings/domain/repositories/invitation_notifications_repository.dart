import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';

abstract class InvitationNotificationsRepository {
  Future<Either<Failure, bool>> setEnabled({required bool enabled});
  bool getSavedEnabled();
}
