import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/encrypted_media_attachment.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_reply_entity.dart';
import 'package:rose_gold_app_messenger/features/core/database/app_database.dart';

abstract class ChatLocalDataSource {
  Future<void> saveMessage(MessageEntity message);
  Future<void> saveMessages(List<MessageEntity> messages);
  Future<List<MessageEntity>> getRoomMessages({required String roomId});
  Stream<List<MessageEntity>> watchRoomMessages({required String roomId});
  Future<List<MessageEntity>> searchMessages({required String query, String? roomId});
  Future<void> deleteMessage({required String messageId});
  Future<void> clearRoom({required String roomId});
  Future<void> markMessagesAsReadByPeer({required String roomId, required String peerUserId, DateTime? readBefore});

  // Reactions locales
  Future<void> saveReaction({
    required String roomId,
    required String messageId,
    required String userId,
    required String emoji,
    String? createdAt,
  });
  Future<void> deleteReaction({required String messageId, required String userId, String? emoji});
  Future<void> saveReactions(List<Map<String, dynamic>> reactionRows);
  Future<List<Map<String, dynamic>>> getRoomReactions({required String roomId});
  Stream<List<Map<String, dynamic>>> watchRoomReactions({required String roomId});
  Future<void> markMessageMediaAsDeleted({required String messageId});
  Future<MessageEntity?> getLocalMessageById({required String messageId});
  Future<bool> editLocalMessage({required String messageId, required String newDecryptedContent});
  Future<({bool existed, String? storagePath})> markLocalMessageAsDeleted({required String messageId});
  Future<({bool existed, String? storagePath})> markLocalMessageAsModerated({
    required String messageId,
    String? reason,
  });
}

class ChatLocalDataSourceImpl extends ChatLocalDataSource {
  new({required this.database});

  static const String botModeratedPrefix = '[BOT_MODERATED]:';

  final AppDatabase database;

  ({String text, EncryptedMediaAttachment? attachment, MessageReplyEntity? replyTo}) _extractPayload({
    required String rawContent,
    EncryptedMediaAttachment? existingAttachment,
    MessageReplyEntity? existingReplyTo,
  }) {
    if (rawContent.startsWith('{') && rawContent.contains('"text"')) {
      try {
        final dynamic decoded = jsonDecode(rawContent);
        if (decoded is Map) {
          final String text = (decoded['text'] as String?) ?? '';
          EncryptedMediaAttachment? attachment = existingAttachment;
          MessageReplyEntity? replyTo = existingReplyTo;

          if (attachment == null && decoded.containsKey('attachment')) {
            final dynamic rawAttachment = decoded['attachment'];
            if (rawAttachment is Map) {
              attachment = EncryptedMediaAttachment.fromJson(Map<String, dynamic>.from(rawAttachment));
            }
          }

          if (replyTo == null && decoded.containsKey('reply_to')) {
            final dynamic rawReply = decoded['reply_to'];
            if (rawReply is Map) {
              replyTo = MessageReplyEntity.fromJson(Map<String, dynamic>.from(rawReply));
            }
          }

          return (text: text, attachment: attachment, replyTo: replyTo);
        }
      } on Exception {
        // Ignorer si le format n'est pas un JSON valide
      }
    }
    return (text: rawContent, attachment: existingAttachment, replyTo: existingReplyTo);
  }

  @override
  Future<void> saveMessage(MessageEntity message) async {
    final ({EncryptedMediaAttachment? attachment, MessageReplyEntity? replyTo, String text}) extracted = _extractPayload(
      rawContent: message.decryptedContent,
      existingAttachment: message.attachment,
      existingReplyTo: message.replyTo,
    );

    final String? attachmentJson = extracted.attachment != null ? jsonEncode(extracted.attachment!.toJson()) : null;
    final String? readByJson = message.readBy.isNotEmpty ? jsonEncode(message.readBy) : null;
    final String? replyToJson = extracted.replyTo != null ? jsonEncode(extracted.replyTo!.toJson()) : null;

    await database
        .into(database.localMessages)
        .insertOnConflictUpdate(
          LocalMessagesCompanion.insert(
            id: message.id,
            roomId: message.roomId,
            senderId: message.senderId,
            decryptedContent: extracted.text,
            keyFingerprint: message.keyFingerprint,
            mediaUrl: Value<String?>(message.mediaUrl),
            attachmentJson: Value<String?>(attachmentJson),
            createdAt: message.createdAt,
            senderUsername: Value<String?>(message.senderUsername),
            senderAvatarUrl: Value<String?>(message.senderAvatarUrl),
            readBy: Value<String?>(readByJson),
            replyToJson: Value<String?>(replyToJson),
            isEdited: Value<bool>(message.isEdited),
            isDeleted: Value<bool>(message.isDeleted),
          ),
        );
  }

  @override
  Future<void> saveMessages(List<MessageEntity> messages) async {
    await database.batch((Batch batch) {
      batch.insertAllOnConflictUpdate(
        database.localMessages,
        messages.map(
          (MessageEntity message) {
            final ({EncryptedMediaAttachment? attachment, MessageReplyEntity? replyTo, String text}) extracted = _extractPayload(
              rawContent: message.decryptedContent,
              existingAttachment: message.attachment,
              existingReplyTo: message.replyTo,
            );

            final String? attachmentJson = extracted.attachment != null ? jsonEncode(extracted.attachment!.toJson()) : null;
            final String? readByJson = message.readBy.isNotEmpty ? jsonEncode(message.readBy) : null;
            final String? replyToJson = extracted.replyTo != null ? jsonEncode(extracted.replyTo!.toJson()) : null;

            return LocalMessagesCompanion.insert(
              id: message.id,
              roomId: message.roomId,
              senderId: message.senderId,
              decryptedContent: extracted.text,
              keyFingerprint: message.keyFingerprint,
              mediaUrl: Value<String?>(message.mediaUrl),
              attachmentJson: Value<String?>(attachmentJson),
              createdAt: message.createdAt,
              senderUsername: Value<String?>(message.senderUsername),
              senderAvatarUrl: Value<String?>(message.senderAvatarUrl),
              readBy: Value<String?>(readByJson),
              replyToJson: Value<String?>(replyToJson),
              isEdited: Value<bool>(message.isEdited),
              isDeleted: Value<bool>(message.isDeleted),
            );
          },
        ),
      );
    });
  }

  @override
  Future<List<MessageEntity>> getRoomMessages({required String roomId}) async {
    final SimpleSelectStatement<$LocalMessagesTable, LocalMessage> query = database.select(database.localMessages)
      ..where(($LocalMessagesTable tbl) => tbl.roomId.equals(roomId))
      ..orderBy(<OrderClauseGenerator<$LocalMessagesTable>>[
        ($LocalMessagesTable tbl) => OrderingTerm.asc(tbl.createdAt),
      ]);

    final List<LocalMessage> rows = await query.get();
    return rows.map(_toEntity).toList();
  }

  @override
  Stream<List<MessageEntity>> watchRoomMessages({required String roomId}) {
    final SimpleSelectStatement<$LocalMessagesTable, LocalMessage> query = database.select(database.localMessages)
      ..where(($LocalMessagesTable tbl) => tbl.roomId.equals(roomId))
      ..orderBy(<OrderClauseGenerator<$LocalMessagesTable>>[
        ($LocalMessagesTable tbl) => OrderingTerm.asc(tbl.createdAt),
      ]);

    return query.watch().map(
      (List<LocalMessage> rows) => rows.map(_toEntity).toList(),
    );
  }

  @override
  Future<List<MessageEntity>> searchMessages({required String query, String? roomId}) async {
    final SimpleSelectStatement<$LocalMessagesTable, LocalMessage> statement = database.select(database.localMessages)
      ..where(($LocalMessagesTable tbl) {
        final Expression<bool> contentMatch = tbl.decryptedContent.like('%$query%') & tbl.isDeleted.equals(false);
        if (roomId != null) {
          return contentMatch & tbl.roomId.equals(roomId);
        }
        return contentMatch;
      })
      ..orderBy(<OrderClauseGenerator<$LocalMessagesTable>>[
        ($LocalMessagesTable tbl) => OrderingTerm.desc(tbl.createdAt),
      ]);

    final List<LocalMessage> rows = await statement.get();
    return rows.map(_toEntity).toList();
  }

  @override
  Future<void> deleteMessage({required String messageId}) async {
    await (database.delete(database.localMessages)..where(($LocalMessagesTable tbl) => tbl.id.equals(messageId))).go();
    await (database.delete(database.localReactions)..where(($LocalReactionsTable tbl) => tbl.messageId.equals(messageId))).go();
  }

  @override
  Future<void> clearRoom({required String roomId}) async {
    await (database.delete(database.localMessages)..where(($LocalMessagesTable tbl) => tbl.roomId.equals(roomId))).go();
    await (database.delete(database.localReactions)..where(($LocalReactionsTable tbl) => tbl.roomId.equals(roomId))).go();
  }

  @override
  Future<void> markMessagesAsReadByPeer({required String roomId, required String peerUserId, DateTime? readBefore}) async {
    final SimpleSelectStatement<$LocalMessagesTable, LocalMessage> query = database.select(database.localMessages)
      ..where(($LocalMessagesTable tbl) => tbl.roomId.equals(roomId) & tbl.senderId.isNotValue(peerUserId));

    final List<LocalMessage> rows = await query.get();

    for (final LocalMessage row in rows) {
      if (readBefore != null) {
        final DateTime? msgDate = DateTime.tryParse(row.createdAt);
        if (msgDate != null && msgDate.isAfter(readBefore)) {
          continue;
        }
      }

      List<String> readBy = const <String>[];
      if (row.readBy != null && row.readBy!.isNotEmpty) {
        try {
          final dynamic decoded = jsonDecode(row.readBy!);
          if (decoded is List) {
            readBy = decoded.map((Object? e) => e.toString()).toList();
          }
        } on Exception {
          readBy = const <String>[];
        }
      }

      if (!readBy.contains(peerUserId)) {
        final List<String> updated = <String>[...readBy, peerUserId];
        await (database.update(
          database.localMessages,
        )..where(($LocalMessagesTable tbl) => tbl.id.equals(row.id))).write(LocalMessagesCompanion(readBy: Value<String?>(jsonEncode(updated))));
      }
    }
  }

  @override
  Future<void> saveReaction({
    required String roomId,
    required String messageId,
    required String userId,
    required String emoji,
    String? createdAt,
  }) async {
    final String id = '${messageId}_${userId}_$emoji';
    final String effectiveCreatedAt = createdAt ?? DateTime.now().toUtc().toIso8601String();

    await database
        .into(database.localReactions)
        .insertOnConflictUpdate(
          LocalReactionsCompanion.insert(
            id: id,
            roomId: roomId,
            messageId: messageId,
            userId: userId,
            emoji: emoji,
            createdAt: effectiveCreatedAt,
          ),
        );
  }

  @override
  Future<void> deleteReaction({required String messageId, required String userId, String? emoji}) async {
    if (emoji != null) {
      final String id = '${messageId}_${userId}_$emoji';
      await (database.delete(database.localReactions)..where(($LocalReactionsTable tbl) => tbl.id.equals(id))).go();
    } else {
      await (database.delete(
        database.localReactions,
      )..where(($LocalReactionsTable tbl) => tbl.messageId.equals(messageId) & tbl.userId.equals(userId))).go();
    }
  }

  @override
  Future<void> saveReactions(List<Map<String, dynamic>> reactionRows) async {
    await database.batch((Batch batch) {
      batch.insertAllOnConflictUpdate(
        database.localReactions,
        reactionRows.map((Map<String, dynamic> row) {
          final String messageId = row['message_id'] as String;
          final String userId = row['user_id'] as String;
          final String emoji = row['emoji'] as String;
          final String roomId = (row['room_id'] as String?) ?? '';
          final String createdAt = (row['created_at'] as String?) ?? DateTime.now().toUtc().toIso8601String();
          final String id = '${messageId}_${userId}_$emoji';

          return LocalReactionsCompanion.insert(
            id: id,
            roomId: roomId,
            messageId: messageId,
            userId: userId,
            emoji: emoji,
            createdAt: createdAt,
          );
        }),
      );
    });
  }

  @override
  Future<List<Map<String, dynamic>>> getRoomReactions({required String roomId}) async {
    final SimpleSelectStatement<$LocalReactionsTable, LocalReaction> query = database.select(database.localReactions)
      ..where(($LocalReactionsTable tbl) => tbl.roomId.equals(roomId));
    final List<LocalReaction> rows = await query.get();
    return rows
        .map(
          (LocalReaction r) => <String, dynamic>{
            'id': r.id,
            'room_id': r.roomId,
            'message_id': r.messageId,
            'user_id': r.userId,
            'emoji': r.emoji,
            'created_at': r.createdAt,
          },
        )
        .toList();
  }

  @override
  Stream<List<Map<String, dynamic>>> watchRoomReactions({required String roomId}) {
    final SimpleSelectStatement<$LocalReactionsTable, LocalReaction> query = database.select(database.localReactions)
      ..where(($LocalReactionsTable tbl) => tbl.roomId.equals(roomId));
    return query.watch().map((List<LocalReaction> rows) {
      return rows
          .map(
            (LocalReaction r) => <String, dynamic>{
              'id': r.id,
              'room_id': r.roomId,
              'message_id': r.messageId,
              'user_id': r.userId,
              'emoji': r.emoji,
              'created_at': r.createdAt,
            },
          )
          .toList();
    });
  }

  @override
  Future<void> markMessageMediaAsDeleted({required String messageId}) async {
    final SimpleSelectStatement<$LocalMessagesTable, LocalMessage> query = database.select(database.localMessages)
      ..where(($LocalMessagesTable tbl) => tbl.id.equals(messageId));
    final LocalMessage? row = await query.getSingleOrNull();
    if (row == null || row.attachmentJson == null || row.attachmentJson!.isEmpty) {
      return;
    }

    try {
      final dynamic decoded = jsonDecode(row.attachmentJson!);
      if (decoded is Map<String, dynamic>) {
        final Map<String, dynamic> updatedMap = Map<String, dynamic>.from(decoded)..['is_deleted'] = true;
        await (database.update(database.localMessages)..where(($LocalMessagesTable tbl) => tbl.id.equals(messageId))).write(
          LocalMessagesCompanion(
            attachmentJson: Value<String?>(jsonEncode(updatedMap)),
          ),
        );
      }
    } on Exception catch (_) {}
  }

  MessageEntity _toEntity(LocalMessage row) {
    EncryptedMediaAttachment? attachment;
    if (row.attachmentJson != null && row.attachmentJson!.isNotEmpty) {
      try {
        final dynamic decoded = jsonDecode(row.attachmentJson!);
        if (decoded is Map) {
          attachment = EncryptedMediaAttachment.fromJson(Map<String, dynamic>.from(decoded));
        }
      } on Exception {
        attachment = null;
      }
    }

    List<String> readBy = const <String>[];
    if (row.readBy != null && row.readBy!.isNotEmpty) {
      try {
        final dynamic decoded = jsonDecode(row.readBy!);
        if (decoded is List) {
          readBy = decoded.map((Object? e) => e.toString()).toList();
        }
      } on Exception {
        readBy = const <String>[];
      }
    }

    MessageReplyEntity? replyTo;
    if (row.replyToJson != null && row.replyToJson!.isNotEmpty) {
      try {
        final dynamic decoded = jsonDecode(row.replyToJson!);
        if (decoded is Map) {
          replyTo = MessageReplyEntity.fromJson(Map<String, dynamic>.from(decoded));
        }
      } on Exception {
        replyTo = null;
      }
    }

    final ({EncryptedMediaAttachment? attachment, MessageReplyEntity? replyTo, String text}) extracted = _extractPayload(
      rawContent: row.decryptedContent,
      existingAttachment: attachment,
      existingReplyTo: replyTo,
    );

    if (extracted.text != row.decryptedContent || extracted.attachment != attachment || extracted.replyTo != replyTo) {
      final String? newAttachmentJson = extracted.attachment != null ? jsonEncode(extracted.attachment!.toJson()) : null;
      final String? newReplyToJson = extracted.replyTo != null ? jsonEncode(extracted.replyTo!.toJson()) : null;
      unawaited(
        (database.update(database.localMessages)..where(($LocalMessagesTable tbl) => tbl.id.equals(row.id))).write(
          LocalMessagesCompanion(
            decryptedContent: Value<String>(extracted.text),
            attachmentJson: Value<String?>(newAttachmentJson),
            replyToJson: Value<String?>(newReplyToJson),
          ),
        ),
      );
    }

    return MessageEntity(
      id: row.id,
      roomId: row.roomId,
      senderId: row.senderId,
      decryptedContent: extracted.text,
      keyFingerprint: row.keyFingerprint,
      createdAt: row.createdAt,
      senderUsername: row.senderUsername,
      senderAvatarUrl: row.senderAvatarUrl,
      mediaUrl: row.mediaUrl,
      attachment: extracted.attachment,
      readBy: readBy,
      replyTo: extracted.replyTo,
      isEdited: row.isEdited,
      isDeleted: row.isDeleted,
    );
  }

  @override
  Future<MessageEntity?> getLocalMessageById({required String messageId}) async {
    final LocalMessage? row = await (database.select(
      database.localMessages,
    )..where(($LocalMessagesTable tbl) => tbl.id.equals(messageId))).getSingleOrNull();
    if (row == null) {
      return null;
    }
    return _toEntity(row);
  }

  @override
  Future<bool> editLocalMessage({required String messageId, required String newDecryptedContent}) async {
    final LocalMessage? row = await (database.select(
      database.localMessages,
    )..where(($LocalMessagesTable tbl) => tbl.id.equals(messageId))).getSingleOrNull();
    if (row == null || row.isDeleted) {
      return false;
    }

    await (database.update(database.localMessages)..where(($LocalMessagesTable tbl) => tbl.id.equals(messageId))).write(
      LocalMessagesCompanion(
        decryptedContent: Value<String>(newDecryptedContent),
        isEdited: const Value<bool>(true),
      ),
    );
    return true;
  }

  @override
  Future<({bool existed, String? storagePath})> markLocalMessageAsDeleted({required String messageId}) async {
    final LocalMessage? row = await (database.select(
      database.localMessages,
    )..where(($LocalMessagesTable tbl) => tbl.id.equals(messageId))).getSingleOrNull();
    if (row == null) {
      return (existed: false, storagePath: null);
    }

    final MessageEntity existing = _toEntity(row);
    final String? storagePath = existing.attachment?.storagePath;

    await (database.update(database.localMessages)..where(($LocalMessagesTable tbl) => tbl.id.equals(messageId))).write(
      const LocalMessagesCompanion(
        decryptedContent: Value<String>(''),
        isDeleted: Value<bool>(true),
        isEdited: Value<bool>(false),
        attachmentJson: Value<String?>(null),
        replyToJson: Value<String?>(null),
      ),
    );
    await (database.delete(database.localReactions)..where(($LocalReactionsTable tbl) => tbl.messageId.equals(messageId))).go();

    return (existed: true, storagePath: storagePath);
  }

  @override
  Future<({bool existed, String? storagePath})> markLocalMessageAsModerated({
    required String messageId,
    String? reason,
  }) async {
    final LocalMessage? row = await (database.select(
      database.localMessages,
    )..where(($LocalMessagesTable tbl) => tbl.id.equals(messageId))).getSingleOrNull();
    if (row == null) {
      return (existed: false, storagePath: null);
    }

    final MessageEntity existing = _toEntity(row);
    final String? storagePath = existing.attachment?.storagePath;
    final String marker = '$botModeratedPrefix${reason?.trim() ?? ''}';

    await (database.update(database.localMessages)..where(($LocalMessagesTable tbl) => tbl.id.equals(messageId))).write(
      LocalMessagesCompanion(
        decryptedContent: Value<String>(marker),
        isDeleted: const Value<bool>(true),
        isEdited: const Value<bool>(false),
        attachmentJson: const Value<String?>(null),
        replyToJson: const Value<String?>(null),
      ),
    );
    await (database.delete(database.localReactions)..where(($LocalReactionsTable tbl) => tbl.messageId.equals(messageId))).go();

    return (existed: true, storagePath: storagePath);
  }
}
