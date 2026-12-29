import 'dart:typed_data';

import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/encrypted_media_attachment.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_reply_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/pinned_message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/params.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';

abstract class ChatRepository {
  Future<Either<Failure, void>> initializeAndPublishKeys();
  Future<Either<Failure, String>> getLocalPublicKey();
  Future<Either<Failure, String?>> getPeerPublicKey({required String userId});
  Future<Either<Failure, MessageEntity>> sendEncryptedMessage({required SendEncryptedMessageParams params});
  Stream<Either<Failure, List<MessageEntity>>> getChatMessagesStream({required GetChatMessagesStreamParams params});
  Future<Either<Failure, List<MessageEntity>>> searchMessages({required SearchMessagesParams params});
  Future<Either<Failure, String>> getPassphrase();
  Future<Either<Failure, void>> updatePassphrase({required String newPassphrase});
  Future<Either<Failure, String>> regenerateRandomPassphrase();
  Future<Either<Failure, Uint8List>> downloadAndDecryptMedia({required EncryptedMediaAttachment attachment});
  Future<Either<Failure, void>> rotateRoomKeyForNewMember({
    required String roomId,
    required String newMemberId,
  });
  Future<Either<Failure, void>> toggleReaction({required ToggleMessageReactionParams params});
  Stream<List<Map<String, dynamic>>> getRoomReactionsStream({required String roomId});
  Future<void> markRoomMessagesAsRead({required String roomId});
  Future<void> markMessagesAsReadByPeer({required String roomId, required String peerUserId, DateTime? readBefore});
  Future<Either<Failure, void>> deleteMessageMedia({
    required String roomId,
    required String messageId,
    required String storagePath,
  });
  Future<void> markLocalMediaAsDeleted({
    required String messageId,
    String? storagePath,
  });
  Future<Either<Failure, ({PinnedMessageEntity? pinnedMessage, bool isRoomOwner})>> getRoomPinInfo({
    required String roomId,
  });
  Future<Either<Failure, void>> setRoomPinnedMessage({
    required String roomId,
    PinnedMessageEntity? pinnedMessage,
  });
  Future<Either<Failure, void>> clearRoomHistory({required String roomId});
  Future<Either<Failure, void>> editMessage({
    required String roomId,
    required String messageId,
    required String newPlainText,
    required String keyFingerprint,
    EncryptedMediaAttachment? existingAttachment,
    MessageReplyEntity? existingReplyTo,
  });
  Future<Either<Failure, void>> deleteMessage({
    required String roomId,
    required String messageId,
    String? storagePath,
  });
  Stream<List<Map<String, dynamic>>> getRoomMessageMutationsStream({required String roomId});
  Future<void> syncRoomMessageMutations({
    required String roomId,
    required List<Map<String, dynamic>> mutationRows,
  });
  Future<Either<Failure, void>> shareRoomKeyWithSecurityBot({required String roomId});
}
