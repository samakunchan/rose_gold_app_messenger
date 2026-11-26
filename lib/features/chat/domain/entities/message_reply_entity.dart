import 'dart:convert';

import 'package:equatable/equatable.dart';

class MessageReplyEntity extends Equatable {
  const new({
    required this.messageId,
    required this.senderName,
    required this.text,
    this.senderId,
  });

  factory fromJson(Map<String, dynamic> json) {
    String text = (json['text'] as String?) ?? '';
    if (text.startsWith('{') && text.contains('"text"')) {
      try {
        final dynamic decoded = jsonDecode(text);
        if (decoded is Map && decoded.containsKey('text')) {
          text = (decoded['text'] as String?) ?? text;
        }
      } on Exception {
        // Ignorer si le format n'est pas un JSON valide
      }
    }

    return .new(
      messageId: (json['message_id'] as String?) ?? '',
      senderName: (json['sender_name'] as String?) ?? 'Utilisateur',
      text: text,
      senderId: json['sender_id'] as String?,
    );
  }

  final String messageId;
  final String senderName;
  final String text;
  final String? senderId;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'message_id': messageId,
    'sender_name': senderName,
    'text': text,
    if (senderId != null) 'sender_id': senderId,
  };

  @override
  List<Object?> get props => <Object?>[messageId, senderName, text, senderId];
}
