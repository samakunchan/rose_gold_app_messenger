import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/entities/push_notification_payload_entity.dart';

abstract class PushNotificationsRepository {
  Future<Either<Failure, String?>> registerDeviceToken({
    required String userId,
    required bool invitationNotificationsEnabled,
  });

  Future<Either<Failure, void>> syncInvitationPreference({
    required bool enabled,
    String? userId,
    String? token,
  });

  Future<Either<Failure, void>> unregisterDeviceToken({String? cachedToken});

  Stream<String> get onTokenRefresh;
  Stream<PushNotificationPayloadEntity> get onNotificationOpenedApp;
  Future<PushNotificationPayloadEntity?> getInitialNotification();
}
