import 'package:rose_gold_app_messenger/features/chat/domain/usecases/share_room_key_with_security_bot_use_case.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/security/data/datasources/security_remote_data_source.dart';
import 'package:rose_gold_app_messenger/features/security/data/repositories/security_repository_impl.dart';
import 'package:rose_gold_app_messenger/features/security/domain/repositories/security_repository.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/block_user_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/get_blocked_users_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/get_room_members_trust_scores_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/report_invitation_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/report_message_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/report_room_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/set_member_trust_level_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/set_room_security_bot_enabled_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/unblock_user_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/watch_my_trust_score_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/watch_room_security_bot_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/signals/security_signals.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void initSecurityDI() {
  kGetIt
    /// Security - DataSource
    ..registerLazySingleton<SecurityRemoteDataSource>(
      () => SecurityRemoteDataSourceImpl(client: kGetIt<SupabaseClient>()),
    )
    /// Security - Repository
    ..registerLazySingleton<SecurityRepository>(
      () => SecurityRepositoryImpl(remoteDataSource: kGetIt<SecurityRemoteDataSource>()),
    )
    /// Security - Use cases
    ..registerLazySingleton<GetBlockedUsersUseCase>(() => GetBlockedUsersUseCase(kGetIt<SecurityRepository>()))
    ..registerLazySingleton<BlockUserUseCase>(() => BlockUserUseCase(kGetIt<SecurityRepository>()))
    ..registerLazySingleton<UnblockUserUseCase>(() => UnblockUserUseCase(kGetIt<SecurityRepository>()))
    ..registerLazySingleton<ReportInvitationUseCase>(() => ReportInvitationUseCase(kGetIt<SecurityRepository>()))
    ..registerLazySingleton<ReportRoomUseCase>(() => ReportRoomUseCase(kGetIt<SecurityRepository>()))
    ..registerLazySingleton<ReportMessageUseCase>(() => ReportMessageUseCase(kGetIt<SecurityRepository>()))
    ..registerLazySingleton<WatchRoomSecurityBotUseCase>(() => WatchRoomSecurityBotUseCase(kGetIt<SecurityRepository>()))
    ..registerLazySingleton<WatchMyTrustScoreUseCase>(() => WatchMyTrustScoreUseCase(kGetIt<SecurityRepository>()))
    ..registerLazySingleton<GetRoomMembersTrustScoresUseCase>(
      () => GetRoomMembersTrustScoresUseCase(kGetIt<SecurityRepository>()),
    )
    ..registerLazySingleton<SetMemberTrustLevelUseCase>(
      () => SetMemberTrustLevelUseCase(kGetIt<SecurityRepository>()),
    )
    ..registerLazySingleton<SetRoomSecurityBotEnabledUseCase>(
      () => SetRoomSecurityBotEnabledUseCase(kGetIt<SecurityRepository>()),
    )
    /// Security - Signals
    ..registerLazySingleton<SecuritySignals>(
      () => SecuritySignals(
        getBlockedUsersUseCase: kGetIt<GetBlockedUsersUseCase>(),
        blockUserUseCase: kGetIt<BlockUserUseCase>(),
        unblockUserUseCase: kGetIt<UnblockUserUseCase>(),
        reportInvitationUseCase: kGetIt<ReportInvitationUseCase>(),
        reportRoomUseCase: kGetIt<ReportRoomUseCase>(),
        reportMessageUseCase: kGetIt<ReportMessageUseCase>(),
        watchRoomSecurityBotUseCase: kGetIt<WatchRoomSecurityBotUseCase>(),
        watchMyTrustScoreUseCase: kGetIt<WatchMyTrustScoreUseCase>(),
        getRoomMembersTrustScoresUseCase: kGetIt<GetRoomMembersTrustScoresUseCase>(),
        setMemberTrustLevelUseCase: kGetIt<SetMemberTrustLevelUseCase>(),
        setRoomSecurityBotEnabledUseCase: kGetIt<SetRoomSecurityBotEnabledUseCase>(),
        shareRoomKeyWithSecurityBotUseCase: kGetIt<ShareRoomKeyWithSecurityBotUseCase>(),
        supabaseClient: kGetIt<SupabaseClient>(),
      ),
    );
}
