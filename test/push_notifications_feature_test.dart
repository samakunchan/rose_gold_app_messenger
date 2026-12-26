import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rose_gold_app_messenger/features/notifications/data/datasources/fcm_data_source.dart';
import 'package:rose_gold_app_messenger/features/notifications/data/datasources/push_token_remote_data_source.dart';
import 'package:rose_gold_app_messenger/features/notifications/data/repositories/push_notifications_repository_impl.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/entities/notification_status.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/entities/push_notification_payload_entity.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/repositories/push_notifications_repository.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/usecases/register_push_token_use_case.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/usecases/sync_invitation_push_preference_use_case.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/usecases/unregister_push_token_use_case.dart';
import 'package:rose_gold_app_messenger/features/notifications/presentation/signals/push_notifications_signals.dart';

class _FakeFcmDataSource implements FcmDataSource {
  bool available = true;
  bool permissionGranted = true;
  String? stubToken = 'fcm-token-123';
  PushNotificationPayloadEntity? stubInitialNotification;

  final StreamController<String> tokenRefreshController = StreamController<String>.broadcast();
  final StreamController<PushNotificationPayloadEntity> openedController =
      StreamController<PushNotificationPayloadEntity>.broadcast();

  @override
  bool get isAvailable => available;

  @override
  String get platformName => 'android';

  @override
  Future<bool> requestPermission() async => permissionGranted;

  @override
  Future<String?> getToken() async => stubToken;

  @override
  Stream<String> get onTokenRefresh => tokenRefreshController.stream;

  @override
  Stream<PushNotificationPayloadEntity> get onNotificationOpenedApp => openedController.stream;

  @override
  Future<PushNotificationPayloadEntity?> getInitialNotification() async => stubInitialNotification;
}

class _FakePushTokenRemoteDataSource implements PushTokenRemoteDataSource {
  String? stubCurrentUserId = 'user-42';
  String? lastUserId;
  String? lastToken;
  String? lastPlatform;
  NotificationStatus? lastStatus;
  String? deletedToken;

  @override
  String? get currentAuthenticatedUserId => stubCurrentUserId;

  @override
  Future<void> upsertPushToken({
    required String userId,
    required String token,
    required String platform,
    required NotificationStatus status,
  }) async {
    lastUserId = userId;
    lastToken = token;
    lastPlatform = platform;
    lastStatus = status;
  }

  @override
  Future<void> updateNotificationStatus({
    required String userId,
    required NotificationStatus status,
    String? token,
  }) async {
    lastUserId = userId;
    lastToken = token;
    lastStatus = status;
  }

  @override
  Future<void> deletePushToken({required String token}) async {
    deletedToken = token;
  }
}

void main() {
  test('PushNotificationsSignals registers device token, syncs preference, and unregisters on sign out', () async {
    final _FakeFcmDataSource fcm = _FakeFcmDataSource();
    final _FakePushTokenRemoteDataSource remote = _FakePushTokenRemoteDataSource();
    final PushNotificationsRepository repository = PushNotificationsRepositoryImpl(
      fcmDataSource: fcm,
      remoteDataSource: remote,
    );
    final PushNotificationsSignals signals = PushNotificationsSignals(
      repository: repository,
      registerPushTokenUseCase: RegisterPushTokenUseCase(repository),
      syncInvitationPushPreferenceUseCase: SyncInvitationPushPreferenceUseCase(repository),
      unregisterPushTokenUseCase: UnregisterPushTokenUseCase(repository),
    );

    int navigatedToHomeCount = 0;

    await signals.initializeForUser(
      userId: 'user-42',
      invitationNotificationsEnabled: true,
      onNavigateToInvitations: () => navigatedToHomeCount++,
    );

    expect(signals.isRegistered.value, isTrue);
    expect(signals.currentToken.value, equals('fcm-token-123'));
    expect(remote.lastUserId, equals('user-42'));
    expect(remote.lastPlatform, equals('android'));
    expect(remote.lastStatus, equals(NotificationStatus.notificationsOn));
    expect(remote.lastStatus?.dbValue, equals('NOTIFICATIONS_ON'));

    // Changement de préférence -> synchronisé sur le backend en NOTIFICATIONS_OFF
    await signals.syncInvitationPreference(enabled: false);
    expect(remote.lastStatus, equals(NotificationStatus.notificationsOff));
    expect(remote.lastStatus?.dbValue, equals('NOTIFICATIONS_OFF'));
    expect(remote.lastToken, equals('fcm-token-123'));

    // Clic sur une notification système d'invitation -> redirige vers l'accueil
    fcm.openedController.add(
      const PushNotificationPayloadEntity(
        type: 'room_invitation',
        invitationId: 'inv-99',
        roomId: 'room-1',
        rawData: <String, dynamic>{'type': 'room_invitation', 'invitation_id': 'inv-99'},
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(navigatedToHomeCount, equals(1));
    expect(signals.lastTappedNotification.value?.invitationId, equals('inv-99'));

    // Déconnexion -> supprime le token en base
    await signals.unregisterCurrentDevice();
    expect(remote.deletedToken, equals('fcm-token-123'));
    expect(signals.isRegistered.value, isFalse);
    expect(signals.currentToken.value, isNull);

    await fcm.tokenRefreshController.close();
    await fcm.openedController.close();
  });

  test('PushNotificationsSignals skips registration gracefully when permission is denied or platform unavailable', () async {
    final _FakeFcmDataSource fcm = _FakeFcmDataSource()..permissionGranted = false;
    final _FakePushTokenRemoteDataSource remote = _FakePushTokenRemoteDataSource();
    final PushNotificationsRepository repository = PushNotificationsRepositoryImpl(
      fcmDataSource: fcm,
      remoteDataSource: remote,
    );
    final PushNotificationsSignals signals = PushNotificationsSignals(
      repository: repository,
      registerPushTokenUseCase: RegisterPushTokenUseCase(repository),
      syncInvitationPushPreferenceUseCase: SyncInvitationPushPreferenceUseCase(repository),
      unregisterPushTokenUseCase: UnregisterPushTokenUseCase(repository),
    );

    await signals.initializeForUser(userId: 'user-42', invitationNotificationsEnabled: true);

    expect(signals.isRegistered.value, isFalse);
    expect(signals.currentToken.value, isNull);
    expect(remote.lastToken, isNull);

    await fcm.tokenRefreshController.close();
    await fcm.openedController.close();
  });

  test('PushNotificationsSignals syncs preference using currentAuthenticatedUserId even after hot reload', () async {
    final _FakeFcmDataSource fcm = _FakeFcmDataSource()..stubToken = 'fcm-hot-reload-token';
    final _FakePushTokenRemoteDataSource remote = _FakePushTokenRemoteDataSource()..stubCurrentUserId = 'user-hot-99';
    final PushNotificationsRepository repository = PushNotificationsRepositoryImpl(
      fcmDataSource: fcm,
      remoteDataSource: remote,
    );
    final PushNotificationsSignals signals = PushNotificationsSignals(
      repository: repository,
      registerPushTokenUseCase: RegisterPushTokenUseCase(repository),
      syncInvitationPushPreferenceUseCase: SyncInvitationPushPreferenceUseCase(repository),
      unregisterPushTokenUseCase: UnregisterPushTokenUseCase(repository),
    );

    // Sans avoir appelé initializeForUser (ex: après un Hot Reload/Restart)
    await signals.syncInvitationPreference(enabled: false);

    expect(remote.lastUserId, equals('user-hot-99'));
    expect(remote.lastToken, equals('fcm-hot-reload-token'));
    expect(remote.lastStatus, equals(NotificationStatus.notificationsOff));

    await fcm.tokenRefreshController.close();
    await fcm.openedController.close();
  });
}
