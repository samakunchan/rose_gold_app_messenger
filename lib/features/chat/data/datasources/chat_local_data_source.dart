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
}

class ChatLocalDataSourceImpl extends ChatLocalDataSource {
  new({required this.database});

  final AppDatabase database;

  @override
  Future<void> saveMessage(MessageEntity message) async {
    final String? attachmentJson = message.attachment != null ? jsonEncode(message.attachment!.toJson()) : null;
    final String? readByJson = message.readBy.isNotEmpty ? jsonEncode(message.readBy) : null;
    final String? replyToJson = message.replyTo != null ? jsonEncode(message.replyTo!.toJson()) : null;

    await database
        .into(database.localMessages)
        .insertOnConflictUpdate(
          LocalMessagesCompanion.insert(
            id: message.id,
            roomId: message.roomId,
            senderId: message.senderId,
            decryptedContent: message.decryptedContent,
            keyFingerprint: message.keyFingerprint,
            mediaUrl: Value<String?>(message.mediaUrl),
            attachmentJson: Value<String?>(attachmentJson),
            createdAt: message.createdAt,
            senderUsername: Value<String?>(message.senderUsername),
            senderAvatarUrl: Value<String?>(message.senderAvatarUrl),
            readBy: Value<String?>(readByJson),
            replyToJson: Value<String?>(replyToJson),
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
            final String? attachmentJson = message.attachment != null ? jsonEncode(message.attachment!.toJson()) : null;
            final String? readByJson = message.readBy.isNotEmpty ? jsonEncode(message.readBy) : null;
            final String? replyToJson = message.replyTo != null ? jsonEncode(message.replyTo!.toJson()) : null;

            return LocalMessagesCompanion.insert(
              id: message.id,
              roomId: message.roomId,
              senderId: message.senderId,
              decryptedContent: message.decryptedContent,
              keyFingerprint: message.keyFingerprint,
              mediaUrl: Value<String?>(message.mediaUrl),
              attachmentJson: Value<String?>(attachmentJson),
              createdAt: message.createdAt,
              senderUsername: Value<String?>(message.senderUsername),
              senderAvatarUrl: Value<String?>(message.senderAvatarUrl),
              readBy: Value<String?>(readByJson),
              replyToJson: Value<String?>(replyToJson),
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
        final Expression<bool> contentMatch = tbl.decryptedContent.like('%$query%');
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

  MessageEntity _toEntity(LocalMessage row) {
    EncryptedMediaAttachment? attachment;
    if (row.attachmentJson != null && row.attachmentJson!.isNotEmpty) {
      try {
        final dynamic decoded = jsonDecode(row.attachmentJson!);
        if (decoded is Map<String, dynamic>) {
          attachment = EncryptedMediaAttachment.fromJson(decoded);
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
        if (decoded is Map<String, dynamic>) {
          replyTo = MessageReplyEntity.fromJson(decoded);
        }
      } on Exception {
        replyTo = null;
      }
    }

    return MessageEntity(
      id: row.id,
      roomId: row.roomId,
      senderId: row.senderId,
      decryptedContent: row.decryptedContent,
      keyFingerprint: row.keyFingerprint,
      createdAt: row.createdAt,
      senderUsername: row.senderUsername,
      senderAvatarUrl: row.senderAvatarUrl,
      mediaUrl: row.mediaUrl,
      attachment: attachment,
      readBy: readBy,
      replyTo: replyTo,
    );
  }
}
