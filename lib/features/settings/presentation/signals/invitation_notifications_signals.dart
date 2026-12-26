import 'dart:async';

import 'package:dart_either/dart_either.dart';
import 'package:flutter/foundation.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/notifications/presentation/signals/push_notifications_signals.dart';
import 'package:rose_gold_app_messenger/features/settings/domain/repositories/invitation_notifications_repository.dart';
import 'package:rose_gold_app_messenger/features/settings/domain/use_cases/set_invitation_notifications_use_case.dart';
import 'package:signals_flutter/signals_flutter.dart';

class InvitationNotificationsSignals {
  new({
    required this.setInvitationNotificationsUseCase,
    required this.repository,
  }) {
    isEnabled.value = repository.getSavedEnabled();
  }

  final SetInvitationNotificationsUseCase setInvitationNotificationsUseCase;
  final InvitationNotificationsRepository repository;
  final Signal<bool> isEnabled = Signal<bool>(true);

  Future<void> setEnabled({required bool enabled}) async {
    final Either<Failure, bool> result = await setInvitationNotificationsUseCase(enabled: enabled);

    result.fold(
      ifLeft: (Failure failure) {
        if (kDebugMode) {
          print(failure);
        }
      },
      ifRight: (bool saved) {
        isEnabled.value = saved;
        if (kGetIt.isRegistered<PushNotificationsSignals>()) {
          unawaited(kGetIt<PushNotificationsSignals>().syncInvitationPreference(enabled: saved));
        }
      },
    );
  }
}
