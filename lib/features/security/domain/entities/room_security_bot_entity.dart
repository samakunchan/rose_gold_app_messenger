import 'package:equatable/equatable.dart';

class RoomSecurityBotEntity extends Equatable {
  const new({
    required this.roomId,
    required this.isEnabled,
    required this.cleanMessagesCount,
    required this.autoDisabled,
    this.cleanThreshold = 5,
  });

  final String roomId;
  final bool isEnabled;
  final int cleanMessagesCount;
  final bool autoDisabled;
  final int cleanThreshold;

  @override
  List<Object?> get props => <Object?>[
    roomId,
    isEnabled,
    cleanMessagesCount,
    autoDisabled,
    cleanThreshold,
  ];
}
