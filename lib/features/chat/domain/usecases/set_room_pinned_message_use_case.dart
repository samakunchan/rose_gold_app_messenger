import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/pinned_message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/repositories/chat_repository.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';

class SetRoomPinnedMessageUseCase {
  const new({required this.repository});

  final ChatRepository repository;

  Future<Either<Failure, void>> call({
    required String roomId,
    PinnedMessageEntity? pinnedMessage,
  }) {
    return repository.setRoomPinnedMessage(
      roomId: roomId,
      pinnedMessage: pinnedMessage,
    );
  }
}
