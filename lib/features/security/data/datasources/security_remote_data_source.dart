import 'dart:convert';

import 'package:rose_gold_app_messenger/features/security/data/models/blocked_user_model.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/room_member_trust_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/room_security_bot_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/user_trust_score_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class SecurityRemoteDataSource {
  Future<({String publicKey, int cleanThreshold, int trustRecoveryThreshold})?> getSecurityBotConfig();
  Stream<RoomSecurityBotEntity?> watchRoomSecurityBot({required String roomId});
  Stream<UserTrustScoreEntity?> watchMyTrustScore();
  Future<List<RoomMemberTrustEntity>> getRoomMembersTrustScores({required String roomId});
  Future<bool> setMemberTrustLevel({
    required String roomId,
    required String targetUserId,
    required int trustLevel,
  });
  Future<bool> setRoomSecurityBotEnabled({required String roomId, required bool enabled});
  Future<List<BlockedUserModel>> getBlockedUsers();
  Future<bool> blockUser({required String blockedUserId});
  Future<bool> unblockUser({required String blockedUserId});
  Future<bool> reportInvitation({
    required String reportedUserId,
    required String roomId,
    required String invitationId,
    required String reason,
    String? details,
    bool blockUser = true,
  });
  Future<bool> reportRoom({
    required String reportedUserId,
    required String roomId,
    required String reason,
    String? details,
    bool blockOwner = false,
  });
  Future<bool> reportMessage({
    required String reportedUserId,
    required String roomId,
    required String messageId,
    required String reason,
    String? reportedContent,
    String? details,
    bool blockUser = false,
  });
}

class SecurityRemoteDataSourceImpl implements SecurityRemoteDataSource {
  new({required this.client});

  final SupabaseClient client;
  ({String publicKey, int cleanThreshold, int trustRecoveryThreshold})? _cachedBotConfig;

  @override
  Future<({String publicKey, int cleanThreshold, int trustRecoveryThreshold})?> getSecurityBotConfig() async {
    if (_cachedBotConfig != null) {
      return _cachedBotConfig;
    }

    try {
      final FunctionResponse response = await client.functions.invoke(
        'moderate-message',
        method: HttpMethod.get,
      );
      final dynamic rawData = response.data;
      final dynamic data = rawData is String ? jsonDecode(rawData) : rawData;
      if (data is Map) {
        final String? pubKey = data['public_key'] as String?;
        final int threshold = (data['clean_threshold'] as num?)?.toInt() ?? 5;
        final int recoveryThreshold = (data['trust_recovery_threshold'] as num?)?.toInt() ?? 5;
        if (pubKey != null && pubKey.isNotEmpty) {
          return _cachedBotConfig = (
            publicKey: pubKey,
            cleanThreshold: threshold,
            trustRecoveryThreshold: recoveryThreshold,
          );
        }
      }
    } on Object catch (_) {
      // Edge function may be starting up in local dev
    }

    return null;
  }

  @override
  Stream<RoomSecurityBotEntity?> watchRoomSecurityBot({required String roomId}) {
    return client
        .from('rooms')
        .stream(primaryKey: <String>['id'])
        .eq('id', roomId)
        .asyncMap((List<Map<String, dynamic>> rows) async {
          if (rows.isEmpty) {
            return null;
          }
          final Map<String, dynamic> row = rows.first;
          final ({int cleanThreshold, String publicKey, int trustRecoveryThreshold})? config = await getSecurityBotConfig();

          return RoomSecurityBotEntity(
            roomId: (row['id'] as String?) ?? roomId,
            isEnabled: (row['security_bot_enabled'] as bool?) ?? true,
            cleanMessagesCount: (row['security_bot_clean_count'] as num?)?.toInt() ?? 0,
            autoDisabled: (row['security_bot_auto_disabled'] as bool?) ?? false,
            cleanThreshold: config?.cleanThreshold ?? 5,
          );
        });
  }

  @override
  Stream<UserTrustScoreEntity?> watchMyTrustScore() {
    final String? currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null || currentUserId.isEmpty) {
      return Stream<UserTrustScoreEntity?>.value(null);
    }

    return client
        .from('user_trust_scores')
        .stream(primaryKey: <String>['user_id'])
        .eq('user_id', currentUserId)
        .asyncMap((List<Map<String, dynamic>> rows) async {
          final ({int cleanThreshold, String publicKey, int trustRecoveryThreshold})? config = await getSecurityBotConfig();
          final int recoveryThreshold = config?.trustRecoveryThreshold ?? 5;

          if (rows.isEmpty) {
            return UserTrustScoreEntity(
              userId: currentUserId,
              trustLevel: 5,
              recoveryThreshold: recoveryThreshold,
            );
          }

          final Map<String, dynamic> row = rows.first;
          final String? restrictedRaw = row['restricted_until'] as String?;

          return UserTrustScoreEntity(
            userId: (row['user_id'] as String?) ?? currentUserId,
            trustLevel: (row['trust_level'] as num?)?.toInt() ?? 5,
            cleanMessagesStreak: (row['clean_messages_streak'] as num?)?.toInt() ?? 0,
            infractionsCount: (row['infractions_count'] as num?)?.toInt() ?? 0,
            restrictedUntil: restrictedRaw != null ? DateTime.tryParse(restrictedRaw)?.toUtc() : null,
            lastReason: row['last_reason'] as String?,
            recoveryThreshold: recoveryThreshold,
          );
        });
  }

  @override
  Future<bool> setRoomSecurityBotEnabled({required String roomId, required bool enabled}) async {
    await client.rpc<void>(
      'set_room_security_bot',
      params: <String, dynamic>{
        'p_room_id': roomId,
        'p_enabled': enabled,
      },
    );

    return true;
  }

  @override
  Future<List<RoomMemberTrustEntity>> getRoomMembersTrustScores({required String roomId}) async {
    final ({int cleanThreshold, String publicKey, int trustRecoveryThreshold})? config = await getSecurityBotConfig();
    final int recoveryThreshold = config?.trustRecoveryThreshold ?? 5;
    final List<dynamic> rows = await client.rpc<List<dynamic>>(
      'get_room_members_trust_scores',
      params: <String, dynamic>{'p_room_id': roomId},
    );

    return rows.whereType<Map<String, dynamic>>().map((Map<String, dynamic> row) {
      final String? restrictedRaw = row['restricted_until'] as String?;
      return RoomMemberTrustEntity(
        userId: row['user_id'] as String,
        username: row['username'] as String?,
        userTag: row['user_tag'] as String?,
        avatarUrl: row['avatar_url'] as String?,
        role: (row['role'] as String?) ?? 'member',
        trustLevel: (row['trust_level'] as num?)?.toInt() ?? 5,
        cleanMessagesStreak: (row['clean_messages_streak'] as num?)?.toInt() ?? 0,
        recoveryThreshold: recoveryThreshold,
        restrictedUntil: restrictedRaw != null ? DateTime.tryParse(restrictedRaw)?.toUtc() : null,
      );
    }).toList();
  }

  @override
  Future<bool> setMemberTrustLevel({
    required String roomId,
    required String targetUserId,
    required int trustLevel,
  }) async {
    await client.rpc<void>(
      'owner_set_member_trust_level',
      params: <String, dynamic>{
        'p_room_id': roomId,
        'p_target_user_id': targetUserId,
        'p_trust_level': trustLevel,
      },
    );

    return true;
  }

  @override
  Future<List<BlockedUserModel>> getBlockedUsers() async {
    final String? currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      return <BlockedUserModel>[];
    }

    final List<Map<String, dynamic>> rows = await client
        .from('blocked_users')
        .select('id, blocker_id, blocked_id, created_at')
        .eq('blocker_id', currentUserId)
        .order('created_at', ascending: false);

    if (rows.isEmpty) {
      return <BlockedUserModel>[];
    }

    final List<String> blockedIds = rows.map((Map<String, dynamic> r) => r['blocked_id'] as String).toList();
    final List<Map<String, dynamic>> profiles = await client
        .from('profiles')
        .select('id, username, user_tag, avatar_url')
        .inFilter('id', blockedIds);

    final Map<String, Map<String, dynamic>> profileMap = <String, Map<String, dynamic>>{
      for (final Map<String, dynamic> p in profiles) p['id'] as String: p,
    };

    return rows.map((Map<String, dynamic> r) {
      final Map<String, dynamic>? profile = profileMap[r['blocked_id'] as String];
      return BlockedUserModel(
        id: r['id'] as String,
        blockerId: r['blocker_id'] as String,
        blockedId: r['blocked_id'] as String,
        createdAt: r['created_at'] as String,
        username: profile?['username'] as String?,
        userTag: profile?['user_tag'] as String?,
        avatarUrl: profile?['avatar_url'] as String?,
      );
    }).toList();
  }

  @override
  Future<bool> blockUser({required String blockedUserId}) async {
    final String? currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      return false;
    }

    await client.from('blocked_users').upsert(
      <String, dynamic>{
        'blocker_id': currentUserId,
        'blocked_id': blockedUserId,
      },
      onConflict: 'blocker_id,blocked_id',
    );

    return true;
  }

  @override
  Future<bool> unblockUser({required String blockedUserId}) async {
    final String? currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      return false;
    }

    await client.from('blocked_users').delete().eq('blocker_id', currentUserId).eq('blocked_id', blockedUserId);

    return true;
  }

  @override
  Future<bool> reportInvitation({
    required String reportedUserId,
    required String roomId,
    required String invitationId,
    required String reason,
    String? details,
    bool blockUser = true,
  }) async {
    final String? currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      return false;
    }

    await client.from('reports').insert(<String, dynamic>{
      'reporter_id': currentUserId,
      'reported_user_id': reportedUserId,
      'room_id': roomId,
      'invitation_id': invitationId,
      'reason': reason,
      if (details != null && details.trim().isNotEmpty) 'details': details.trim(),
    });

    await client.from('room_invitations').update(<String, dynamic>{'status': 'reported'}).eq('id', invitationId);

    if (blockUser) {
      await this.blockUser(blockedUserId: reportedUserId);
    }

    return true;
  }

  @override
  Future<bool> reportRoom({
    required String reportedUserId,
    required String roomId,
    required String reason,
    String? details,
    bool blockOwner = false,
  }) async {
    final String? currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      return false;
    }

    String targetUserId = reportedUserId;
    if (targetUserId.isEmpty) {
      final PostgrestMap? roomRow = await client.from('rooms').select('created_by').eq('id', roomId).maybeSingle();
      targetUserId = (roomRow?['created_by'] as String?) ?? currentUserId;
    }

    await client.from('reports').insert(<String, dynamic>{
      'reporter_id': currentUserId,
      'reported_user_id': targetUserId,
      'room_id': roomId,
      'reason': reason,
      if (details != null && details.trim().isNotEmpty) 'details': details.trim(),
    });

    await client
        .from('room_invitations')
        .update(<String, dynamic>{'status': 'reported'})
        .eq('room_id', roomId)
        .eq('invited_user_id', currentUserId);

    if (blockOwner && targetUserId != currentUserId) {
      await blockUser(blockedUserId: targetUserId);
    }

    return true;
  }

  @override
  Future<bool> reportMessage({
    required String reportedUserId,
    required String roomId,
    required String messageId,
    required String reason,
    String? reportedContent,
    String? details,
    bool blockUser = false,
  }) async {
    final String? currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      return false;
    }

    await client.from('reports').insert(<String, dynamic>{
      'reporter_id': currentUserId,
      'reported_user_id': reportedUserId,
      'room_id': roomId,
      'message_id': messageId,
      'reason': reason,
      if (reportedContent != null && reportedContent.trim().isNotEmpty) 'reported_message_content': reportedContent.trim(),
      if (details != null && details.trim().isNotEmpty) 'details': details.trim(),
    });

    if (blockUser && reportedUserId != currentUserId) {
      await this.blockUser(blockedUserId: reportedUserId);
    }

    return true;
  }
}
