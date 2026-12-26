import 'dart:async';

import 'package:dart_either/dart_either.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/entities/push_notification_payload_entity.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/repositories/push_notifications_repository.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/usecases/register_push_token_use_case.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/usecases/sync_invitation_push_preference_use_case.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/usecases/unregister_push_token_use_case.dart';
import 'package:signals_flutter/signals_flutter.dart';

class PushNotificationsSignals {
  new({
    required this.repository,
    required this.registerPushTokenUseCase,
    required this.syncInvitationPushPreferenceUseCase,
    required this.unregisterPushTokenUseCase,
  });

  final PushNotificationsRepository repository;
  final RegisterPushTokenUseCase registerPushTokenUseCase;
  final SyncInvitationPushPreferenceUseCase syncInvitationPushPreferenceUseCase;
  final UnregisterPushTokenUseCase unregisterPushTokenUseCase;

  final Signal<String?> currentToken = Signal<String?>(null);
  final Signal<bool> isRegistered = Signal<bool>(false);
  final Signal<PushNotificationPayloadEntity?> lastTappedNotification = Signal<PushNotificationPayloadEntity?>(null);

  String? _activeUserId;
  bool _lastKnownInvitationPreference = true;
  bool _initialNotificationChecked = false;
  StreamSubscription<String>? _tokenRefreshSubscription;
  StreamSubscription<PushNotificationPayloadEntity>? _openedNotificationSubscription;

  Future<void> initializeForUser({
    required String userId,
    required bool invitationNotificationsEnabled,
    VoidCallback? onNavigateToInvitations,
  }) async {
    _activeUserId = userId;
    _lastKnownInvitationPreference = invitationNotificationsEnabled;

    final Either<Failure, String?> result = await registerPushTokenUseCase(
      userId: userId,
      invitationNotificationsEnabled: invitationNotificationsEnabled,
    );

    result.fold(
      ifLeft: (Failure failure) {
        isRegistered.value = false;
        if (kDebugMode) {
          print('PushNotificationsSignals register error: ${failure.message}');
        }
      },
      ifRight: (String? token) {
        currentToken.value = token;
        isRegistered.value = token != null && token.isNotEmpty;
      },
    );

    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = repository.onTokenRefresh.listen((String refreshedToken) {
      final String? targetUserId = _activeUserId;
      if (targetUserId == null || refreshedToken.isEmpty) {
        return;
      }
      currentToken.value = refreshedToken;
      unawaited(
        registerPushTokenUseCase(
          userId: targetUserId,
          invitationNotificationsEnabled: _lastKnownInvitationPreference,
        ),
      );
    });

    await _openedNotificationSubscription?.cancel();
    _openedNotificationSubscription = repository.onNotificationOpenedApp.listen(
      (PushNotificationPayloadEntity payload) => _handleTappedNotification(payload, onNavigateToInvitations),
    );

    if (!_initialNotificationChecked) {
      _initialNotificationChecked = true;
      final PushNotificationPayloadEntity? initialPayload = await repository.getInitialNotification();
      if (initialPayload != null) {
        _handleTappedNotification(initialPayload, onNavigateToInvitations);
      }
    }
  }

  Future<void> syncInvitationPreference({required bool enabled}) async {
    _lastKnownInvitationPreference = enabled;

    await syncInvitationPushPreferenceUseCase(
      userId: _activeUserId,
      enabled: enabled,
      token: currentToken.value,
    );
  }

  Future<void> unregisterCurrentDevice() async {
    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = null;
    await _openedNotificationSubscription?.cancel();
    _openedNotificationSubscription = null;

    final String? tokenToRemove = currentToken.value;
    _activeUserId = null;
    currentToken.value = null;
    isRegistered.value = false;

    await unregisterPushTokenUseCase(cachedToken: tokenToRemove);
  }

  void _handleTappedNotification(PushNotificationPayloadEntity payload, VoidCallback? onNavigateToInvitations) {
    lastTappedNotification.value = payload;
    if (payload.isRoomInvitation) {
      if (onNavigateToInvitations != null) {
        onNavigateToInvitations();
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          rootNavigatorKey.currentState?.popUntil((Route<dynamic> route) => route.isFirst);
        });
      }
    }
  }
}
