import 'dart:convert';
import 'dart:ui';

import 'package:intl/intl.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/encrypted_media_attachment.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_reaction_group_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_reply_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/pinned_message_entity.dart';
import 'package:rose_gold_app_messenger/l10n/app/app_localizations.dart';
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
  bool get isModeratedByBot => isDeleted && entity.decryptedContent.startsWith('[BOT_MODERATED]:');
  String? get moderationReason {
    if (!isModeratedByBot) {
      return null;
    }
    final String rawReason = entity.decryptedContent.substring('[BOT_MODERATED]:'.length).trim();
    return rawReason.isEmpty ? null : rawReason;
  }

  String get content {
    if (isModeratedByBot) {
      return '';
    }
    final String raw = entity.decryptedContent;
    if (raw.startsWith('{') && raw.contains('"text"')) {
      try {
        final dynamic decoded = jsonDecode(raw);
        if (decoded is Map && decoded.containsKey('text')) {
          return (decoded['text'] as String?) ?? raw;
        }
      } on Exception {
        // Ignorer si le format n'est pas un JSON valide
      }
    }
    return raw;
  }

  String? get mediaUrl => entity.mediaUrl;
  EncryptedMediaAttachment? get attachment {
    if (entity.attachment != null) {
      return entity.attachment;
    }
    final String raw = entity.decryptedContent;
    if (raw.startsWith('{') && raw.contains('"attachment"')) {
      try {
        final dynamic decoded = jsonDecode(raw);
        if (decoded is Map && decoded.containsKey('attachment')) {
          final dynamic rawAttachment = decoded['attachment'];
          if (rawAttachment is Map) {
            return EncryptedMediaAttachment.fromJson(Map<String, dynamic>.from(rawAttachment));
          }
        }
      } on Exception {
        // Ignorer si le format n'est pas un JSON valide
      }
    }
    return null;
  }

  bool get isEdited => entity.isEdited;
  bool get isDeleted => entity.isDeleted;
  bool get hasMedia => !isDeleted && attachment != null;
  bool get isMediaDeleted => attachment?.isDeleted ?? false;
  bool get isImage => !isMediaDeleted && (attachment?.mimeType.startsWith('image/') ?? false);
  bool get isVideo => !isMediaDeleted && (attachment?.mimeType.startsWith('video/') ?? false);
  String? get mediaFileName => attachment?.fileName;
  int? get mediaFileSize => attachment?.fileSize;
  String get keyFingerprint => entity.keyFingerprint;
  bool get isMe => entity.senderId == currentUserId;
  List<String> get readBy => entity.readBy;
  bool get isRead => entity.readBy.any((String id) => id != entity.senderId);
  List<MessageReactionGroupEntity> get reactions => entity.reactions;
  bool get hasReactions => entity.reactions.isNotEmpty;
  MessageReplyEntity? get replyTo {
    if (entity.replyTo != null) {
      return entity.replyTo;
    }
    final String raw = entity.decryptedContent;
    if (raw.startsWith('{') && raw.contains('"reply_to"')) {
      try {
        final dynamic decoded = jsonDecode(raw);
        if (decoded is Map && decoded.containsKey('reply_to')) {
          final dynamic rawReply = decoded['reply_to'];
          if (rawReply is Map) {
            return MessageReplyEntity.fromJson(Map<String, dynamic>.from(rawReply));
          }
        }
      } on Exception {
        // Ignorer si le format n'est pas un JSON valide
      }
    }
    return null;
  }

  static bool _timeagoInitialized = false;

  static void _ensureTimeagoLocales() {
    if (_timeagoInitialized) {
      return;
    }
    timeago.setLocaleMessages('fr', timeago.FrMessages());
    timeago.setLocaleMessages('fr_short', timeago.FrShortMessages());
    _timeagoInitialized = true;
  }

  static String _capitalizeFirst(String text) {
    if (text.isEmpty) {
      return text;
    }
    return '${text[0].toUpperCase()}${text.substring(1)}';
  }

  bool get hasReply => replyTo != null;
  DateTime get localCreatedAt => DateTime.parse(entity.createdAt).toLocal();
  String get createdAt {
    _ensureTimeagoLocales();
    return timeago.format(DateTime.parse(entity.createdAt), locale: _locale);
  }

  String get hourTime => DateFormat('HH:mm', _locale).format(localCreatedAt);
  String get fullDateTime => DateFormat('dd/MM/yyyy HH:mm').format(localCreatedAt);

  String get calendarDayKey {
    final DateTime d = localCreatedAt;
    final String month = d.month.toString().padLeft(2, '0');
    final String day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$month-$day';
  }

  String formatDateHeader({String? localeCode, DateTime? referenceNow}) {
    _ensureTimeagoLocales();

    final String effectiveLocale = (localeCode != null && localeCode.isNotEmpty) ? localeCode : _locale;
    final String supportedL10nCode = AppLocalizations.supportedLocales.any(
          (Locale l) => l.languageCode == effectiveLocale,
        )
        ? effectiveLocale
        : 'fr';
    final AppLocalizations l10n = lookupAppLocalizations(Locale(supportedL10nCode));

    final DateTime msgLocal = localCreatedAt;
    final DateTime nowLocal = (referenceNow ?? DateTime.now()).toLocal();

    final DateTime todayUtc = DateTime.utc(nowLocal.year, nowLocal.month, nowLocal.day);
    final DateTime msgDayUtc = DateTime.utc(msgLocal.year, msgLocal.month, msgLocal.day);
    final int diffDays = todayUtc.difference(msgDayUtc).inDays;

    if (diffDays == 0) {
      return l10n.chatDateToday;
    }
    if (diffDays == 1) {
      return l10n.chatDateYesterday;
    }
    if (diffDays >= 2 && diffDays <= 7) {
      final String timeagoLocale = effectiveLocale == 'fr' ? 'fr_short' : effectiveLocale;
      final String relative = timeago.format(
        msgDayUtc,
        clock: todayUtc,
        locale: timeagoLocale,
      );
      return _capitalizeFirst(relative);
    }
    return DateFormat('d MMMM yyyy', effectiveLocale).format(msgLocal);
  }

  String get replyPreviewText {
    if (content.isNotEmpty) {
      return content;
    }
    if (isMediaDeleted) {
      return '🗑️ Média supprimé';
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

  PinnedMessageEntity toPinnedMessageEntity() {
    return PinnedMessageEntity(
      messageId: id,
      senderId: senderId,
      senderName: rawSenderUsername,
      text: replyPreviewText,
      pinnedAt: DateTime.now().toUtc().toIso8601String(),
    );
  }
}
