import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/notifications/data/datasources/fcm_data_source.dart';
import 'package:rose_gold_app_messenger/features/notifications/data/datasources/push_token_remote_data_source.dart';
import 'package:rose_gold_app_messenger/features/notifications/data/repositories/push_notifications_repository_impl.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/repositories/push_notifications_repository.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/usecases/register_push_token_use_case.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/usecases/sync_invitation_push_preference_use_case.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/usecases/unregister_push_token_use_case.dart';
import 'package:rose_gold_app_messenger/features/notifications/presentation/signals/push_notifications_signals.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void initNotificationsDI() {
  kGetIt
    /// Data sources
    ..registerLazySingleton<FcmDataSource>(FcmDataSourceImpl.new)
    ..registerLazySingleton<PushTokenRemoteDataSource>(
      () => PushTokenRemoteDataSourceImpl(client: kGetIt<SupabaseClient>()),
    )
    /// Repository
    ..registerLazySingleton<PushNotificationsRepository>(
      () => PushNotificationsRepositoryImpl(
        fcmDataSource: kGetIt<FcmDataSource>(),
        remoteDataSource: kGetIt<PushTokenRemoteDataSource>(),
      ),
    )
    /// Use cases
    ..registerLazySingleton<RegisterPushTokenUseCase>(
      () => RegisterPushTokenUseCase(kGetIt<PushNotificationsRepository>()),
    )
    ..registerLazySingleton<SyncInvitationPushPreferenceUseCase>(
      () => SyncInvitationPushPreferenceUseCase(kGetIt<PushNotificationsRepository>()),
    )
    ..registerLazySingleton<UnregisterPushTokenUseCase>(
      () => UnregisterPushTokenUseCase(kGetIt<PushNotificationsRepository>()),
    )
    /// Signals
    ..registerLazySingleton<PushNotificationsSignals>(
      () => PushNotificationsSignals(
        repository: kGetIt<PushNotificationsRepository>(),
        registerPushTokenUseCase: kGetIt<RegisterPushTokenUseCase>(),
        syncInvitationPushPreferenceUseCase: kGetIt<SyncInvitationPushPreferenceUseCase>(),
        unregisterPushTokenUseCase: kGetIt<UnregisterPushTokenUseCase>(),
      ),
    );
}
