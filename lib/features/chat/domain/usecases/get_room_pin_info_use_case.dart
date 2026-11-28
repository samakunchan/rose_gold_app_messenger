import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/pinned_message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/repositories/chat_repository.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';

class GetRoomPinInfoUseCase {
  const new({required this.repository});

  final ChatRepository repository;

  Future<Either<Failure, ({PinnedMessageEntity? pinnedMessage, bool isRoomOwner})>> call({
    required String roomId,
  }) {
    return repository.getRoomPinInfo(roomId: roomId);
  }
}
