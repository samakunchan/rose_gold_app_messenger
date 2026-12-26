import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/settings/domain/repositories/invitation_notifications_repository.dart';

class SetInvitationNotificationsUseCase {
  const new(this.repository);

  final InvitationNotificationsRepository repository;

  Future<Either<Failure, bool>> call({required bool enabled}) {
    return repository.setEnabled(enabled: enabled);
  }
}
