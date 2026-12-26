import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/repositories/push_notifications_repository.dart';

class UnregisterPushTokenUseCase {
  const new(this.repository);

  final PushNotificationsRepository repository;

  Future<Either<Failure, void>> call({String? cachedToken}) {
    return repository.unregisterDeviceToken(cachedToken: cachedToken);
  }
}
