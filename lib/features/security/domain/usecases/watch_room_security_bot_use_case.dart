import 'package:rose_gold_app_messenger/features/security/domain/entities/room_security_bot_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/repositories/security_repository.dart';

class WatchRoomSecurityBotUseCase {
  const new(this.repository);

  final SecurityRepository repository;

  Stream<RoomSecurityBotEntity?> call({required String roomId}) => repository.watchRoomSecurityBot(roomId: roomId);
}
