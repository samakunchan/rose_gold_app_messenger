import 'dart:async';

import 'package:dart_either/dart_either.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/share_room_key_with_security_bot_use_case.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/blocked_user_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/room_member_trust_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/room_security_bot_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/user_trust_score_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/block_user_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/get_blocked_users_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/get_room_members_trust_scores_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/params.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/report_invitation_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/report_message_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/report_room_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/set_member_trust_level_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/set_room_security_bot_enabled_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/unblock_user_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/watch_my_trust_score_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/watch_room_security_bot_use_case.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/view_models/blocked_user_view_model.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/view_models/room_member_trust_view_model.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/view_models/room_security_bot_view_model.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/view_models/user_trust_score_view_model.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/widgets/trust_level_two_warning_dialog.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SecuritySignals {
  new({
    required this.getBlockedUsersUseCase,
    required this.blockUserUseCase,
    required this.unblockUserUseCase,
    required this.reportInvitationUseCase,
    required this.reportRoomUseCase,
    required this.reportMessageUseCase,
    required this.watchRoomSecurityBotUseCase,
    required this.watchMyTrustScoreUseCase,
    required this.getRoomMembersTrustScoresUseCase,
    required this.setMemberTrustLevelUseCase,
    required this.setRoomSecurityBotEnabledUseCase,
    required this.shareRoomKeyWithSecurityBotUseCase,
    required this.supabaseClient,
  });

  final GetBlockedUsersUseCase getBlockedUsersUseCase;
  final BlockUserUseCase blockUserUseCase;
  final UnblockUserUseCase unblockUserUseCase;
  final ReportInvitationUseCase reportInvitationUseCase;
  final ReportRoomUseCase reportRoomUseCase;
  final ReportMessageUseCase reportMessageUseCase;
  final WatchRoomSecurityBotUseCase watchRoomSecurityBotUseCase;
  final WatchMyTrustScoreUseCase watchMyTrustScoreUseCase;
  final GetRoomMembersTrustScoresUseCase getRoomMembersTrustScoresUseCase;
  final SetMemberTrustLevelUseCase setMemberTrustLevelUseCase;
  final SetRoomSecurityBotEnabledUseCase setRoomSecurityBotEnabledUseCase;
  final ShareRoomKeyWithSecurityBotUseCase shareRoomKeyWithSecurityBotUseCase;
  final SupabaseClient supabaseClient;

  final Signal<List<BlockedUserViewModel>> blockedUsers = signal<List<BlockedUserViewModel>>(<BlockedUserViewModel>[]);
  final Signal<List<RoomMemberTrustViewModel>> roomMembersTrust = signal<List<RoomMemberTrustViewModel>>(<RoomMemberTrustViewModel>[]);
  final Signal<RoomSecurityBotViewModel?> currentRoomBot = signal<RoomSecurityBotViewModel?>(null);
  final Signal<UserTrustScoreViewModel?> myTrustScore = signal<UserTrustScoreViewModel?>(null);
  final Signal<bool> isLoadingMembersTrust = signal<bool>(false);
  final Signal<String?> updatingTrustMemberId = signal<String?>(null);
  final Signal<bool> isBotUpdating = signal<bool>(false);
  final Signal<bool> isLoading = signal<bool>(false);
  final Signal<String?> errorMessage = signal<String?>(null);

  StreamSubscription<RoomSecurityBotEntity?>? _roomBotSubscription;
  StreamSubscription<UserTrustScoreEntity?>? _myTrustSubscription;
  String? _watchedRoomId;
  String? _watchedTrustUserId;
  String? _lastAlertedLevelTwoKey;
  bool _isLevelTwoDialogOpen = false;

  void ensureMyTrustScoreSubscription() {
    final String? uid = supabaseClient.auth.currentUser?.id;
    if (uid == null || uid.isEmpty) {
      unawaited(_myTrustSubscription?.cancel());
      _myTrustSubscription = null;
      _watchedTrustUserId = null;
      _lastAlertedLevelTwoKey = null;
      myTrustScore.value = null;
      return;
    }
    if (_watchedTrustUserId == uid && _myTrustSubscription != null) {
      return;
    }
    _watchedTrustUserId = uid;
    _lastAlertedLevelTwoKey = null;
    unawaited(_myTrustSubscription?.cancel());
    _myTrustSubscription = watchMyTrustScoreUseCase().listen(
      (UserTrustScoreEntity? entity) {
        final int? previousLevel = myTrustScore.value?.trustLevel;
        final UserTrustScoreViewModel? nextVm = entity != null ? UserTrustScoreViewModel(entity) : null;
        myTrustScore.value = nextVm;

        if (nextVm != null && nextVm.trustLevel == 2) {
          final String alertKey = '${nextVm.userId}:${nextVm.infractionsCount}';
          final bool droppedToTwo = previousLevel != null && previousLevel > 2;
          if ((droppedToTwo || _lastAlertedLevelTwoKey == null) && _lastAlertedLevelTwoKey != alertKey) {
            _lastAlertedLevelTwoKey = alertKey;
            _showLevelTwoAlert(nextVm.lastReason);
          }
        }
      },
      onError: (Object error) {
        if (kDebugMode) {
          print('Erreur watchMyTrustScore: $error');
        }
      },
    );
  }

  void _showLevelTwoAlert(String? lastReason) {
    if (_isLevelTwoDialogOpen) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final BuildContext? navContext = rootNavigatorKey.currentContext;
      if (navContext == null || !navContext.mounted || _isLevelTwoDialogOpen) {
        return;
      }
      _isLevelTwoDialogOpen = true;
      await TrustLevelTwoWarningDialog.show(navContext, lastReason: lastReason);
      _isLevelTwoDialogOpen = false;
    });
  }

  void subscribeToRoomSecurityBot(String roomId) {
    if (_watchedRoomId == roomId && _roomBotSubscription != null) {
      return;
    }
    _watchedRoomId = roomId;
    unawaited(_roomBotSubscription?.cancel());
    _roomBotSubscription = watchRoomSecurityBotUseCase(roomId: roomId).listen(
      (RoomSecurityBotEntity? entity) {
        currentRoomBot.value = entity != null ? RoomSecurityBotViewModel(entity) : null;
        if (roomMembersTrust.value.isNotEmpty) {
          unawaited(fetchRoomMembersTrustScores(roomId: roomId));
        }
      },
      onError: (Object error) {
        if (kDebugMode) {
          print('Erreur watchRoomSecurityBot: $error');
        }
      },
    );
  }

  Future<void> clearRoomSecurityBotSubscription() async {
    _watchedRoomId = null;
    await _roomBotSubscription?.cancel();
    _roomBotSubscription = null;
    currentRoomBot.value = null;
  }

  Future<bool> setRoomSecurityBotEnabled({
    required String roomId,
    required bool enabled,
  }) async {
    isBotUpdating.value = true;
    errorMessage.value = null;

    final Either<Failure, bool> result = await setRoomSecurityBotEnabledUseCase(
      SetRoomSecurityBotParams(roomId: roomId, enabled: enabled),
    );

    bool success = false;
    result.fold(
      ifLeft: (Failure failure) {
        errorMessage.value = failure.message;
      },
      ifRight: (bool value) {
        success = value;
        final RoomSecurityBotViewModel? existing = currentRoomBot.value;
        currentRoomBot.value = RoomSecurityBotViewModel(
          RoomSecurityBotEntity(
            roomId: roomId,
            isEnabled: enabled,
            cleanMessagesCount: 0,
            autoDisabled: false,
            cleanThreshold: existing?.cleanThreshold ?? 5,
          ),
        );
      },
    );

    isBotUpdating.value = false;

    if (success && enabled) {
      unawaited(shareRoomKeyWithSecurityBotUseCase(roomId: roomId));
    }

    return success;
  }

  Future<void> fetchRoomMembersTrustScores({required String roomId}) async {
    isLoadingMembersTrust.value = true;
    errorMessage.value = null;

    final String currentUid = supabaseClient.auth.currentUser?.id ?? '';
    final Either<Failure, List<RoomMemberTrustEntity>> result = await getRoomMembersTrustScoresUseCase(
      roomId: roomId,
    );

    result.fold(
      ifLeft: (Failure failure) {
        errorMessage.value = failure.message;
        isLoadingMembersTrust.value = false;
      },
      ifRight: (List<RoomMemberTrustEntity> entities) {
        roomMembersTrust.value = entities
            .map(
              (RoomMemberTrustEntity e) => RoomMemberTrustViewModel(
                e,
                isCurrentUser: e.userId == currentUid,
              ),
            )
            .toList();
        isLoadingMembersTrust.value = false;
      },
    );
  }

  Future<bool> updateRoomMemberTrustLevel({
    required String roomId,
    required String targetUserId,
    required int trustLevel,
  }) async {
    final int clamped = trustLevel.clamp(1, 5);
    updatingTrustMemberId.value = targetUserId;
    errorMessage.value = null;

    final Either<Failure, bool> result = await setMemberTrustLevelUseCase(
      SetMemberTrustLevelParams(
        roomId: roomId,
        targetUserId: targetUserId,
        trustLevel: clamped,
      ),
    );

    bool success = false;
    final String currentUid = supabaseClient.auth.currentUser?.id ?? '';

    result.fold(
      ifLeft: (Failure failure) {
        errorMessage.value = failure.message;
      },
      ifRight: (bool value) {
        success = value;
        final DateTime? nextRestricted = clamped == 1 ? DateTime.now().toUtc().add(const Duration(hours: 24)) : null;
        roomMembersTrust.value = roomMembersTrust.value.map((RoomMemberTrustViewModel vm) {
          if (vm.userId != targetUserId) {
            return vm;
          }
          return RoomMemberTrustViewModel(
            vm.entity.copyWith(
              trustLevel: clamped,
              cleanMessagesStreak: 0,
              restrictedUntil: nextRestricted,
              clearRestrictedUntil: clamped != 1,
            ),
            isCurrentUser: vm.isCurrentUser,
          );
        }).toList();

        if (targetUserId == currentUid) {
          final UserTrustScoreViewModel? existingMy = myTrustScore.value;
          final int previousLevel = existingMy?.trustLevel ?? 5;
          const String manualReason = 'Ajusté manuellement par le propriétaire du salon';
          myTrustScore.value = UserTrustScoreViewModel(
            UserTrustScoreEntity(
              userId: currentUid,
              trustLevel: clamped,
              infractionsCount: existingMy?.infractionsCount ?? 0,
              restrictedUntil: nextRestricted,
              lastReason: clamped == 5 ? null : manualReason,
              recoveryThreshold: existingMy?.recoveryThreshold ?? 5,
            ),
          );
          if (previousLevel > 2 && clamped == 2) {
            _lastAlertedLevelTwoKey = '$currentUid:${existingMy?.infractionsCount ?? 0}';
            _showLevelTwoAlert(manualReason);
          }
        }
      },
    );

    updatingTrustMemberId.value = null;

    if (success && clamped < 5) {
      final RoomSecurityBotViewModel? existingBot = currentRoomBot.value;
      if (existingBot == null || !existingBot.isEnabled) {
        currentRoomBot.value = RoomSecurityBotViewModel(
          RoomSecurityBotEntity(
            roomId: roomId,
            isEnabled: true,
            cleanMessagesCount: 0,
            autoDisabled: false,
            cleanThreshold: existingBot?.cleanThreshold ?? 5,
          ),
        );
      }
      unawaited(shareRoomKeyWithSecurityBotUseCase(roomId: roomId));
    }

    return success;
  }

  bool isUserBlocked(String userId) {
    return blockedUsers.value.any((BlockedUserViewModel u) => u.blockedUserId == userId);
  }

  Future<void> fetchBlockedUsers() async {
    isLoading.value = true;
    errorMessage.value = null;

    final Either<Failure, List<BlockedUserEntity>> result = await getBlockedUsersUseCase();

    result.fold(
      ifLeft: (Failure failure) {
        if (kDebugMode) {
          print(failure);
        }
        errorMessage.value = failure.message;
        isLoading.value = false;
      },
      ifRight: (List<BlockedUserEntity> entities) {
        blockedUsers.value = entities.map(BlockedUserViewModel.new).toList();
        isLoading.value = false;
      },
    );
  }

  Future<bool> blockUser({required String blockedUserId}) async {
    isLoading.value = true;
    errorMessage.value = null;

    final Either<Failure, bool> result = await blockUserUseCase(
      BlockUserParams(blockedUserId: blockedUserId),
    );

    bool success = false;
    await result.fold(
      ifLeft: (Failure failure) async {
        errorMessage.value = failure.message;
      },
      ifRight: (bool value) async {
        success = value;
        await fetchBlockedUsers();
      },
    );

    isLoading.value = false;
    return success;
  }

  Future<bool> unblockUser({required String blockedUserId}) async {
    isLoading.value = true;
    errorMessage.value = null;

    final Either<Failure, bool> result = await unblockUserUseCase(
      UnblockUserParams(blockedUserId: blockedUserId),
    );

    bool success = false;
    result.fold(
      ifLeft: (Failure failure) {
        errorMessage.value = failure.message;
      },
      ifRight: (bool value) {
        success = value;
        blockedUsers.value = blockedUsers.value.where((BlockedUserViewModel u) => u.blockedUserId != blockedUserId).toList();
      },
    );

    isLoading.value = false;
    return success;
  }

  Future<bool> reportInvitation({
    required String reportedUserId,
    required String roomId,
    required String invitationId,
    required String reason,
    String? details,
    bool blockUser = true,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;

    final Either<Failure, bool> result = await reportInvitationUseCase(
      ReportInvitationParams(
        reportedUserId: reportedUserId,
        roomId: roomId,
        invitationId: invitationId,
        reason: reason,
        details: details,
        blockUser: blockUser,
      ),
    );

    bool success = false;
    await result.fold(
      ifLeft: (Failure failure) async {
        errorMessage.value = failure.message;
      },
      ifRight: (bool value) async {
        success = value;
        if (blockUser) {
          await fetchBlockedUsers();
        }
      },
    );

    isLoading.value = false;
    return success;
  }

  Future<bool> reportRoom({
    required String reportedUserId,
    required String roomId,
    required String reason,
    String? details,
    bool blockOwner = false,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;

    final Either<Failure, bool> result = await reportRoomUseCase(
      ReportRoomParams(
        reportedUserId: reportedUserId,
        roomId: roomId,
        reason: reason,
        details: details,
        blockOwner: blockOwner,
      ),
    );

    bool success = false;
    await result.fold(
      ifLeft: (Failure failure) async {
        errorMessage.value = failure.message;
      },
      ifRight: (bool value) async {
        success = value;
        if (blockOwner) {
          await fetchBlockedUsers();
        }
      },
    );

    isLoading.value = false;
    return success;
  }

  Future<bool> reportMessage({
    required String reportedUserId,
    required String roomId,
    required String messageId,
    required String reason,
    String? reportedContent,
    String? details,
    bool blockUser = false,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;

    final Either<Failure, bool> result = await reportMessageUseCase(
      ReportMessageParams(
        reportedUserId: reportedUserId,
        roomId: roomId,
        messageId: messageId,
        reason: reason,
        reportedContent: reportedContent,
        details: details,
        blockUser: blockUser,
      ),
    );

    bool success = false;
    await result.fold(
      ifLeft: (Failure failure) async {
        errorMessage.value = failure.message;
      },
      ifRight: (bool value) async {
        success = value;
        if (blockUser) {
          await fetchBlockedUsers();
        }
      },
    );

    isLoading.value = false;
    return success;
  }
}
