import 'dart:ui';

import 'package:intl/intl.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/encrypted_media_attachment.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_reaction_group_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_reply_entity.dart';
import 'package:timeago/timeago.dart' as timeago;

class MessageViewModel {
  new(this.entity, {required this.currentUserId}) : _locale = PlatformDispatcher.instance.locale.languageCode;

  final MessageEntity entity;
  final String currentUserId;
  final String _locale;

  String get id => entity.id;
  String get roomId => entity.roomId;
  String get senderId => entity.senderId;
  String get senderUsername {
    final String? name = entity.senderUsername?.trim();
    if (name != null && name.isNotEmpty) {
      return isMe ? 'Moi' : name;
    }
    return isMe ? 'Moi' : 'Utilisateur';
  }

  String? get senderAvatarUrl => entity.senderAvatarUrl;
  String get content => entity.decryptedContent;
  String? get mediaUrl => entity.mediaUrl;
  EncryptedMediaAttachment? get attachment => entity.attachment;
  bool get hasMedia => entity.attachment != null;
  bool get isImage => entity.attachment?.mimeType.startsWith('image/') ?? false;
  bool get isVideo => entity.attachment?.mimeType.startsWith('video/') ?? false;
  String? get mediaFileName => entity.attachment?.fileName;
  int? get mediaFileSize => entity.attachment?.fileSize;
  String get keyFingerprint => entity.keyFingerprint;
  bool get isMe => entity.senderId == currentUserId;
  List<String> get readBy => entity.readBy;
  bool get isRead => entity.readBy.any((String id) => id != entity.senderId);
  List<MessageReactionGroupEntity> get reactions => entity.reactions;
  bool get hasReactions => entity.reactions.isNotEmpty;
  MessageReplyEntity? get replyTo => entity.replyTo;
  bool get hasReply => entity.replyTo != null;
  String get createdAt => timeago.format(DateTime.parse(entity.createdAt), locale: _locale);
  String get hourTime => DateFormat('HH:mm', _locale).format(DateTime.parse(entity.createdAt).toLocal());

  String get replyPreviewText {
    if (content.isNotEmpty) {
      return content;
    }
    if (isImage) {
      return '📷 Photo';
    }
    if (isVideo) {
      return '📹 Vidéo';
    }
    if (hasMedia) {
      return '📎 Fichier';
    }
    return '';
  }

  String get rawSenderUsername {
    final String? name = entity.senderUsername?.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
    return 'Utilisateur';
  }

  MessageReplyEntity toReplyEntity() {
    return MessageReplyEntity(
      messageId: id,
      senderId: senderId,
      senderName: rawSenderUsername,
      text: replyPreviewText,
    );
  }
}
