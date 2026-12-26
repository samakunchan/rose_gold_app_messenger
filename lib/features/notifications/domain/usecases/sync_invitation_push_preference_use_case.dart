import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/repositories/push_notifications_repository.dart';

class SyncInvitationPushPreferenceUseCase {
  const new(this.repository);

  final PushNotificationsRepository repository;

  Future<Either<Failure, void>> call({
    required bool enabled,
    String? userId,
    String? token,
  }) {
    return repository.syncInvitationPreference(
      userId: userId,
      enabled: enabled,
      token: token,
    );
  }
}
