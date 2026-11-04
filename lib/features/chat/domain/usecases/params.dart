import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_reply_entity.dart';

class SendEncryptedMessageParams extends Equatable {
  const new({
    required this.roomId,
    this.plainText = '',
    this.peerPublicKeyBase64,
    this.mediaUrl,
    this.mediaBytes,
    this.mediaFileName,
    this.mediaMimeType,
    this.replyTo,
  });

  final String roomId;
  final String plainText;
  final String? peerPublicKeyBase64;
  final String? mediaUrl;
  final Uint8List? mediaBytes;
  final String? mediaFileName;
  final String? mediaMimeType;
  final MessageReplyEntity? replyTo;

  @override
  List<Object?> get props => <Object?>[
    roomId,
    plainText,
    peerPublicKeyBase64,
    mediaUrl,
    mediaBytes,
    mediaFileName,
    mediaMimeType,
    replyTo,
  ];
}

class GetChatMessagesStreamParams extends Equatable {
  const new({
    required this.roomId,
    this.peerPublicKeyBase64,
  });

  final String roomId;
  final String? peerPublicKeyBase64;

  @override
  List<Object?> get props => <Object?>[roomId, peerPublicKeyBase64];
}

class PublishPublicKeyParams extends Equatable {
  const new();

  @override
  List<Object?> get props => <Object?>[];
}

class SearchMessagesParams extends Equatable {
  const new({
    required this.query,
    this.roomId,
  });

  final String query;
  final String? roomId;

  @override
  List<Object?> get props => <Object?>[query, roomId];
}

class ToggleMessageReactionParams extends Equatable {
  const new({
    required this.roomId,
    required this.messageId,
    required this.emoji,
  });

  final String roomId;
  final String messageId;
  final String emoji;

  @override
  List<Object?> get props => <Object?>[roomId, messageId, emoji];
}
