import 'package:equatable/equatable.dart';

class PinnedMessageEntity extends Equatable {
  const new({
    required this.messageId,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.pinnedAt,
  });

  factory fromJson(Map<String, dynamic> json) {
    return .new(
      messageId: (json['message_id'] as String?) ?? '',
      senderId: (json['sender_id'] as String?) ?? '',
      senderName: (json['sender_name'] as String?) ?? 'Utilisateur',
      text: (json['text'] as String?) ?? '',
      pinnedAt: (json['pinned_at'] as String?) ?? '',
    );
  }

  final String messageId;
  final String senderId;
  final String senderName;
  final String text;
  final String pinnedAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'message_id': messageId,
    'sender_id': senderId,
    'sender_name': senderName,
    'text': text,
    'pinned_at': pinnedAt,
  };

  @override
  List<Object?> get props => <Object?>[messageId, senderId, senderName, text, pinnedAt];
}
