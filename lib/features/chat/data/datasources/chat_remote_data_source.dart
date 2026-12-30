import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:rose_gold_app_messenger/features/chat/data/models/message_model.dart';
import 'package:rose_gold_app_messenger/features/chat/data/models/user_public_key_model.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/pinned_message_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class ChatRemoteDataSource {
  Future<void> publishPublicKey({
    required String publicKey,
    required String fingerprint,
  });
  Future<UserPublicKeyModel?> getPeerPublicKey({required String userId});
  Future<List<String>> getActiveRoomPeerPublicKeys({required String roomId});
  Future<List<String>> getPublicKeysByUserIds({required List<String> userIds});
  Future<List<Map<String, dynamic>>> getRoomKeysForUser({required String roomId, required String userId});
  Future<Map<String, dynamic>?> getLatestRoomKeyForUser({required String roomId, required String userId});
  Future<void> saveRoomKeys({required List<Map<String, dynamic>> roomKeys});
  Future<Map<String, String>> getRoomMembersPublicKeys({required String roomId});
  Future<List<String>> getExistingRoomKeyUserIds({required String roomId, String? fingerprint});
  Future<({DateTime? joinedAt, DateTime? updatedAt})?> getMemberTimestamps({
    required String roomId,
    required String userId,
  });
  Future<Map<String, ({String username, String? avatarUrl})>> getProfilesByUserIds({
    required List<String> userIds,
  });
  Future<void> markRoomMessagesAsRead({required String roomId});
  Future<List<({String userId, DateTime lastReadAt})>> getRoomMembersLastRead({required String roomId});
  Future<MessageModel> sendMessage({
    required String roomId,
    required String ciphertext,
    required String nonce,
    required String fingerprint,
    String? mediaUrl,
  });
  Stream<List<MessageModel>> messagesStream({required String roomId});
  Future<String> uploadEncryptedMedia({
    required Uint8List encryptedBytes,
    required String fileExtension,
  });
  Future<Uint8List> downloadEncryptedMedia({required String storagePath});
  Future<void> deleteEncryptedMedia({required String storagePath});
  Future<void> registerEphemeralMedia({required String roomId, required String storagePath});
  Future<bool> acknowledgeMediaDownload({required String storagePath});
  Future<void> toggleReaction({
    required String roomId,
    required String messageId,
    required String emoji,
    required bool isRemoved,
  });
  Stream<List<Map<String, dynamic>>> getRoomReactionsStream({required String roomId});
  Future<({PinnedMessageEntity? pinnedMessage, bool isRoomOwner})> getRoomPinInfo({required String roomId});
  Future<void> setRoomPinnedMessage({
    required String roomId,
    PinnedMessageEntity? pinnedMessage,
  });
  Future<void> updateInTransitMessage({
    required String messageId,
    required String ciphertext,
    required String nonce,
    required String fingerprint,
  });
  Future<void> deleteInTransitMessage({required String messageId});
  Future<void> publishMessageMutation({
    required String roomId,
    required String messageId,
    required String action,
    String? ciphertext,
    String? nonce,
    String? keyFingerprint,
  });
  Stream<List<Map<String, dynamic>>> getRoomMessageMutationsStream({required String roomId});
  Future<void> acknowledgeRoomMessageMutations({required String roomId});
  Future<bool> isRoomSecurityBotEnabled({required String roomId});
  Future<String?> getSecurityBotPublicKey();
  Future<bool> hasRoomBotKey({required String roomId, required String fingerprint});
  Future<void> saveRoomBotKey({
    required String roomId,
    required String fingerprint,
    required String senderPublicKey,
    required String encryptedKey,
    required String nonce,
  });
}

class ChatRemoteDataSourceImpl extends ChatRemoteDataSource {
  new({required this.client});

  final SupabaseClient client;
  String? _cachedBotPublicKey;

  @override
  Future<void> publishPublicKey({required String publicKey, required String fingerprint}) async {
    final User? user = client.auth.currentUser;
    if (user == null) {
      return;
    }

    final Map<String, dynamic> data = <String, dynamic>{
      'user_id': user.id,
      'public_key': publicKey,
      'key_fingerprint': fingerprint,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    await client.from('user_public_keys').upsert(data);
  }

  @override
  Future<UserPublicKeyModel?> getPeerPublicKey({required String userId}) async {
    final PostgrestMap? data = await client.from('user_public_keys').select().eq('user_id', userId).maybeSingle();

    if (data == null) {
      return null;
    }
    return UserPublicKeyModel.fromJson(data);
  }

  @override
  Future<List<String>> getActiveRoomPeerPublicKeys({required String roomId}) async {
    final String currentUserId = client.auth.currentUser?.id ?? '';
    final List<Map<String, dynamic>> members = await client
        .from('room_members')
        .select('user_id')
        .eq('room_id', roomId)
        .neq('user_id', currentUserId);

    if (members.isEmpty) {
      return <String>[];
    }

    final List<String> peerUserIds = members.map((Map<String, dynamic> m) => m['user_id'] as String).toList();

    return await getPublicKeysByUserIds(userIds: peerUserIds);
  }

  @override
  Future<List<String>> getPublicKeysByUserIds({required List<String> userIds}) async {
    if (userIds.isEmpty) {
      return <String>[];
    }

    final List<Map<String, dynamic>> keysData = await client.from('user_public_keys').select('public_key').inFilter('user_id', userIds);

    return keysData.map((Map<String, dynamic> k) => k['public_key'] as String).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> getRoomKeysForUser({required String roomId, required String userId}) async {
    try {
      final List<Map<String, dynamic>> data = await client
          .from('room_keys')
          .select()
          .eq('room_id', roomId)
          .eq('user_id', userId)
          .order('created_at', ascending: true);
      return data;
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur getRoomKeysForUser: $e');
      }
      return <Map<String, dynamic>>[];
    }
  }

  @override
  Future<Map<String, dynamic>?> getLatestRoomKeyForUser({required String roomId, required String userId}) async {
    try {
      final List<Map<String, dynamic>> data = await client
          .from('room_keys')
          .select()
          .eq('room_id', roomId)
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(1);
      return data.isNotEmpty ? data.first : null;
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur getLatestRoomKeyForUser: $e');
      }
      return null;
    }
  }

  @override
  Future<void> saveRoomKeys({required List<Map<String, dynamic>> roomKeys}) async {
    if (roomKeys.isEmpty) return;
    try {
      await client.from('room_keys').upsert(roomKeys, onConflict: 'room_id,user_id,key_fingerprint');
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur saveRoomKeys: $e');
      }
    }
  }

  @override
  Future<Map<String, String>> getRoomMembersPublicKeys({required String roomId}) async {
    try {
      final List<Map<String, dynamic>> members = await client.from('room_members').select('user_id').eq('room_id', roomId);
      final List<String> userIds = members.map((Map<String, dynamic> m) => m['user_id'] as String).toList();
      if (userIds.isEmpty) return <String, String>{};

      final List<Map<String, dynamic>> keysData = await client
          .from('user_public_keys')
          .select('user_id, public_key')
          .inFilter('user_id', userIds);

      return <String, String>{
        for (final Map<String, dynamic> row in keysData) row['user_id'] as String: row['public_key'] as String,
      };
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur getRoomMembersPublicKeys: $e');
      }
      return <String, String>{};
    }
  }

  @override
  Future<List<String>> getExistingRoomKeyUserIds({required String roomId, String? fingerprint}) async {
    try {
      PostgrestFilterBuilder<List<Map<String, dynamic>>> query = client.from('room_keys').select('user_id').eq('room_id', roomId);
      if (fingerprint != null) {
        query = query.eq('key_fingerprint', fingerprint);
      }
      final List<Map<String, dynamic>> data = await query;
      return data.map((Map<String, dynamic> row) => row['user_id'] as String).toList();
    } on Exception catch (_) {
      return <String>[];
    }
  }

  @override
  Future<({DateTime? joinedAt, DateTime? updatedAt})?> getMemberTimestamps({
    required String roomId,
    required String userId,
  }) async {
    try {
      final PostgrestMap? row = await client
          .from('room_members')
          .select('joined_at, updated_at')
          .eq('room_id', roomId)
          .eq('user_id', userId)
          .maybeSingle();
      if (row == null) return null;
      final String? joinedRaw = row['joined_at'] as String?;
      final String? updatedRaw = row['updated_at'] as String?;
      return (
        joinedAt: joinedRaw != null ? DateTime.tryParse(joinedRaw)?.toUtc() : null,
        updatedAt: updatedRaw != null ? DateTime.tryParse(updatedRaw)?.toUtc() : null,
      );
    } on Exception catch (_) {
      return null;
    }
  }

  @override
  Future<Map<String, ({String username, String? avatarUrl})>> getProfilesByUserIds({
    required List<String> userIds,
  }) async {
    if (userIds.isEmpty) {
      return <String, ({String username, String? avatarUrl})>{};
    }
    try {
      final List<Map<String, dynamic>> rows = await client.from('profiles').select('id, username, user_tag, avatar_url').inFilter('id', userIds);

      final Map<String, ({String username, String? avatarUrl})> result = <String, ({String username, String? avatarUrl})>{};
      for (final Map<String, dynamic> row in rows) {
        final String id = row['id'] as String;
        final String? rawUsername = row['username'] as String?;
        final String? rawTag = row['user_tag'] as String?;
        final String username = (rawUsername != null && rawUsername.trim().isNotEmpty)
            ? rawUsername.trim()
            : ((rawTag != null && rawTag.trim().isNotEmpty) ? rawTag.trim() : 'Utilisateur');
        final String? avatarUrl = row['avatar_url'] as String?;
        result[id] = (username: username, avatarUrl: avatarUrl);
      }
      return result;
    } on Exception catch (_) {
      return <String, ({String username, String? avatarUrl})>{};
    }
  }

  @override
  Future<void> markRoomMessagesAsRead({required String roomId}) async {
    try {
      await client.rpc<void>(
        'mark_room_messages_as_read',
        params: <String, dynamic>{'p_room_id': roomId},
      );
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur markRoomMessagesAsRead: $e');
      }
    }
  }

  @override
  Future<List<({String userId, DateTime lastReadAt})>> getRoomMembersLastRead({required String roomId}) async {
    final String currentUserId = client.auth.currentUser?.id ?? '';
    try {
      final List<Map<String, dynamic>> rows = await client
          .from('room_members')
          .select('user_id, last_read_at')
          .eq('room_id', roomId)
          .neq('user_id', currentUserId)
          .not('last_read_at', 'is', null);

      final List<({String userId, DateTime lastReadAt})> result = <({String userId, DateTime lastReadAt})>[];
      for (final Map<String, dynamic> row in rows) {
        final String? uId = row['user_id'] as String?;
        final String? rawDate = row['last_read_at'] as String?;
        if (uId != null && rawDate != null) {
          final DateTime? date = DateTime.tryParse(rawDate)?.toUtc();
          if (date != null) {
            result.add((userId: uId, lastReadAt: date));
          }
        }
      }
      return result;
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur getRoomMembersLastRead: $e');
      }
      return <({String userId, DateTime lastReadAt})>[];
    }
  }

  @override
  Future<MessageModel> sendMessage({
    required String roomId,
    required String ciphertext,
    required String nonce,
    required String fingerprint,
    String? mediaUrl,
  }) async {
    final String currentUserId = client.auth.currentUser!.id;
    final Map<String, dynamic> data = <String, dynamic>{
      'room_id': roomId,
      'sender_id': currentUserId,
      'ciphertext': ciphertext,
      'nonce': nonce,
      'key_fingerprint': fingerprint,
      'media_url': mediaUrl,
    };

    final PostgrestMap created = await client.from('messages').insert(data).select().single();

    return MessageModel.fromJson(created);
  }

  @override
  Stream<List<MessageModel>> messagesStream({required String roomId}) {
    return client
        .from('messages')
        .stream(primaryKey: <String>['id'])
        .eq('room_id', roomId)
        .order('created_at', ascending: true)
        .map((List<Map<String, dynamic>> list) => list.map(MessageModel.fromJson).toList());
  }

  @override
  Future<String> uploadEncryptedMedia({
    required Uint8List encryptedBytes,
    required String fileExtension,
  }) async {
    final String currentUserId = client.auth.currentUser!.id;
    final int timestamp = DateTime.now().millisecondsSinceEpoch;
    final int randomSuffix = Random.secure().nextInt(1000000);
    final String ext = fileExtension.replaceAll('.', '');
    final String path = '$currentUserId/${timestamp}_$randomSuffix.$ext.enc';

    await client.storage
        .from('chat-attachments-encrypted')
        .uploadBinary(
          path,
          encryptedBytes,
          fileOptions: const FileOptions(
            contentType: 'application/octet-stream',
          ),
        );

    return path;
  }

  @override
  Future<Uint8List> downloadEncryptedMedia({required String storagePath}) async {
    final Uint8List bytes = await client.storage.from('chat-attachments-encrypted').download(storagePath);
    return bytes;
  }

  @override
  Future<void> deleteEncryptedMedia({required String storagePath}) async {
    try {
      await client.storage.from('chat-attachments-encrypted').remove(<String>[storagePath]);
    } on Exception {
      // Ignorer si déjà supprimé du bucket
    }
  }

  @override
  Future<void> registerEphemeralMedia({required String roomId, required String storagePath}) async {
    final String? currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      return;
    }
    try {
      await client.from('ephemeral_media').upsert(<String, dynamic>{
        'storage_path': storagePath,
        'room_id': roomId,
        'sender_id': currentUserId,
        'downloaded_by': <String>[currentUserId],
      });
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur registerEphemeralMedia: $e');
      }
    }
  }

  @override
  Future<bool> acknowledgeMediaDownload({required String storagePath}) async {
    try {
      final dynamic result = await client.rpc<dynamic>(
        'acknowledge_media_download',
        params: <String, dynamic>{'p_storage_path': storagePath},
      );
      return result == true;
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur acknowledgeMediaDownload: $e');
      }
      return false;
    }
  }

  @override
  Future<void> toggleReaction({
    required String roomId,
    required String messageId,
    required String emoji,
    required bool isRemoved,
  }) async {
    final String? currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      return;
    }

    await client.from('message_reactions').upsert(<String, dynamic>{
      'room_id': roomId,
      'message_id': messageId,
      'user_id': currentUserId,
      'emoji': emoji,
      'is_removed': isRemoved,
      'read_by': <String>[currentUserId],
    });
  }

  @override
  Stream<List<Map<String, dynamic>>> getRoomReactionsStream({required String roomId}) {
    return client.from('message_reactions').stream(primaryKey: <String>['id']).eq('room_id', roomId);
  }

  @override
  Future<({PinnedMessageEntity? pinnedMessage, bool isRoomOwner})> getRoomPinInfo({required String roomId}) async {
    final String? currentUserId = client.auth.currentUser?.id;
    final Map<String, dynamic>? roomRow = await client.from('rooms').select('pinned_message, created_by').eq('id', roomId).maybeSingle();

    PinnedMessageEntity? pinned;
    final dynamic rawPinned = roomRow?['pinned_message'];
    if (rawPinned is Map) {
      pinned = PinnedMessageEntity.fromJson(Map<String, dynamic>.from(rawPinned));
    }

    bool isOwner = currentUserId != null && roomRow?['created_by'] == currentUserId;
    if (!isOwner && currentUserId != null) {
      final Map<String, dynamic>? memberRow = await client
          .from('room_members')
          .select('role')
          .eq('room_id', roomId)
          .eq('user_id', currentUserId)
          .maybeSingle();
      isOwner = memberRow?['role'] == 'owner';
    }

    return (pinnedMessage: pinned, isRoomOwner: isOwner);
  }

  @override
  Future<void> setRoomPinnedMessage({
    required String roomId,
    PinnedMessageEntity? pinnedMessage,
  }) async {
    await client.rpc<void>(
      'set_room_pinned_message',
      params: <String, dynamic>{
        'p_room_id': roomId,
        'p_pinned_message': pinnedMessage?.toJson(),
      },
    );
  }

  @override
  Future<void> updateInTransitMessage({
    required String messageId,
    required String ciphertext,
    required String nonce,
    required String fingerprint,
  }) async {
    try {
      await client.rpc<void>(
        'update_in_transit_message',
        params: <String, dynamic>{
          'p_message_id': messageId,
          'p_ciphertext': ciphertext,
          'p_nonce': nonce,
          'p_key_fingerprint': fingerprint,
        },
      );
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur updateInTransitMessage: $e');
      }
    }
  }

  @override
  Future<void> deleteInTransitMessage({required String messageId}) async {
    try {
      await client.from('messages').delete().eq('id', messageId);
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur deleteInTransitMessage: $e');
      }
    }
  }

  @override
  Future<void> publishMessageMutation({
    required String roomId,
    required String messageId,
    required String action,
    String? ciphertext,
    String? nonce,
    String? keyFingerprint,
  }) async {
    final String? currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      return;
    }

    await client.from('message_mutations').insert(<String, dynamic>{
      'room_id': roomId,
      'message_id': messageId,
      'sender_id': currentUserId,
      'action': action,
      'ciphertext': ciphertext,
      'nonce': nonce,
      'key_fingerprint': keyFingerprint,
      'read_by': <String>[currentUserId],
    });
  }

  @override
  Stream<List<Map<String, dynamic>>> getRoomMessageMutationsStream({required String roomId}) {
    return client.from('message_mutations').stream(primaryKey: <String>['id']).eq('room_id', roomId).order('created_at', ascending: true);
  }

  @override
  Future<void> acknowledgeRoomMessageMutations({required String roomId}) async {
    try {
      await client.rpc<void>(
        'acknowledge_room_message_mutations',
        params: <String, dynamic>{'p_room_id': roomId},
      );
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur acknowledgeRoomMessageMutations: $e');
      }
    }
  }

  @override
  Future<bool> isRoomSecurityBotEnabled({required String roomId}) async {
    try {
      final Map<String, dynamic>? row = await client
          .from('rooms')
          .select('security_bot_enabled')
          .eq('id', roomId)
          .maybeSingle();
      return (row?['security_bot_enabled'] as bool?) ?? false;
    } on Exception catch (_) {
      return false;
    }
  }

  @override
  Future<String?> getSecurityBotPublicKey() async {
    if (_cachedBotPublicKey != null && _cachedBotPublicKey!.isNotEmpty) {
      return _cachedBotPublicKey;
    }
    try {
      final FunctionResponse res = await client.functions.invoke(
        'moderate-message',
        method: HttpMethod.get,
      );
      final dynamic rawData = res.data;
      final dynamic data = rawData is String ? jsonDecode(rawData) : rawData;
      if (data is Map) {
        final String? pubKey = data['public_key'] as String?;
        if (pubKey != null && pubKey.isNotEmpty) {
          return _cachedBotPublicKey = pubKey;
        }
      }
    } on Object catch (e) {
      if (kDebugMode) {
        print('Erreur getSecurityBotPublicKey: $e');
      }
    }
    return null;
  }

  @override
  Future<bool> hasRoomBotKey({required String roomId, required String fingerprint}) async {
    try {
      final Map<String, dynamic>? row = await client
          .from('room_bot_keys')
          .select('id')
          .eq('room_id', roomId)
          .eq('key_fingerprint', fingerprint)
          .maybeSingle();
      return row != null;
    } on Exception catch (_) {
      return false;
    }
  }

  @override
  Future<void> saveRoomBotKey({
    required String roomId,
    required String fingerprint,
    required String senderPublicKey,
    required String encryptedKey,
    required String nonce,
  }) async {
    final String? currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      return;
    }
    try {
      await client.from('room_bot_keys').upsert(
        <String, dynamic>{
          'room_id': roomId,
          'key_fingerprint': fingerprint,
          'sender_id': currentUserId,
          'sender_public_key': senderPublicKey,
          'encrypted_key': encryptedKey,
          'nonce': nonce,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'room_id,key_fingerprint',
      );
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur saveRoomBotKey: $e');
      }
    }
  }
}
