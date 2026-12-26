import 'package:dart_either/dart_either.dart';
import 'package:flutter/foundation.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/notifications/data/datasources/fcm_data_source.dart';
import 'package:rose_gold_app_messenger/features/notifications/data/datasources/push_token_remote_data_source.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/entities/notification_status.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/entities/push_notification_payload_entity.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/repositories/push_notifications_repository.dart';

class PushNotificationsRepositoryImpl implements PushNotificationsRepository {
  new({
    required this.fcmDataSource,
    required this.remoteDataSource,
  });

  final FcmDataSource fcmDataSource;
  final PushTokenRemoteDataSource remoteDataSource;

  @override
  Future<Either<Failure, String?>> registerDeviceToken({
    required String userId,
    required bool invitationNotificationsEnabled,
  }) async {
    try {
      if (!fcmDataSource.isAvailable) {
        return const Right<Failure, String?>(null);
      }

      final bool granted = await fcmDataSource.requestPermission();
      if (!granted) {
        return const Right<Failure, String?>(null);
      }

      final String? token = await fcmDataSource.getToken();
      if (token == null || token.isEmpty) {
        return const Right<Failure, String?>(null);
      }

      await remoteDataSource.upsertPushToken(
        userId: userId,
        token: token,
        platform: fcmDataSource.platformName,
        status: NotificationStatus.fromEnabled(enabled: invitationNotificationsEnabled),
      );

      return Right<Failure, String?>(token);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur registerDeviceToken: $e\n$stack');
      }
      return const Left<Failure, String?>(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, void>> syncInvitationPreference({
    required bool enabled,
    String? userId,
    String? token,
  }) async {
    try {
      final String? resolvedUserId = (userId != null && userId.isNotEmpty)
          ? userId
          : remoteDataSource.currentAuthenticatedUserId;

      if (resolvedUserId == null || resolvedUserId.isEmpty) {
        return const Right<Failure, void>(null);
      }

      final NotificationStatus status = NotificationStatus.fromEnabled(enabled: enabled);
      final String? resolvedToken = (token != null && token.isNotEmpty)
          ? token
          : (fcmDataSource.isAvailable ? await fcmDataSource.getToken() : null);

      if (resolvedToken != null && resolvedToken.isNotEmpty) {
        await remoteDataSource.upsertPushToken(
          userId: resolvedUserId,
          token: resolvedToken,
          platform: fcmDataSource.platformName,
          status: status,
        );
      } else {
        await remoteDataSource.updateNotificationStatus(
          userId: resolvedUserId,
          status: status,
        );
      }
      return const Right<Failure, void>(null);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur syncInvitationPreference: $e\n$stack');
      }
      return const Left<Failure, void>(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, void>> unregisterDeviceToken({String? cachedToken}) async {
    try {
      final String? token = (cachedToken != null && cachedToken.isNotEmpty)
          ? cachedToken
          : (fcmDataSource.isAvailable ? await fcmDataSource.getToken() : null);

      if (token == null || token.isEmpty) {
        return const Right<Failure, void>(null);
      }

      await remoteDataSource.deletePushToken(token: token);
      return const Right<Failure, void>(null);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur unregisterDeviceToken: $e\n$stack');
      }
      return const Left<Failure, void>(ServerFailure());
    }
  }

  @override
  Stream<String> get onTokenRefresh => fcmDataSource.onTokenRefresh;

  @override
  Stream<PushNotificationPayloadEntity> get onNotificationOpenedApp => fcmDataSource.onNotificationOpenedApp;

  @override
  Future<PushNotificationPayloadEntity?> getInitialNotification() => fcmDataSource.getInitialNotification();
}
