import 'package:equatable/equatable.dart';

class PushNotificationPayloadEntity extends Equatable {
  const new({
    required this.rawData,
    this.type,
    this.invitationId,
    this.roomId,
    this.title,
    this.body,
  });

  final String? type;
  final String? invitationId;
  final String? roomId;
  final String? title;
  final String? body;
  final Map<String, dynamic> rawData;

  bool get isRoomInvitation => type == 'room_invitation';

  @override
  List<Object?> get props => <Object?>[type, invitationId, roomId, title, body, rawData];
}
