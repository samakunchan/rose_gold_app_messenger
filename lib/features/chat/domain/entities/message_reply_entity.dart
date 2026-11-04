import 'package:equatable/equatable.dart';

class MessageReplyEntity extends Equatable {
  const new({
    required this.messageId,
    required this.senderName,
    required this.text,
    this.senderId,
  });

  factory fromJson(Map<String, dynamic> json) {
    return .new(
      messageId: (json['message_id'] as String?) ?? '',
      senderName: (json['sender_name'] as String?) ?? 'Utilisateur',
      text: (json['text'] as String?) ?? '',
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
