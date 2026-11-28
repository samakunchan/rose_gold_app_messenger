import 'package:rose_gold_app_messenger/features/chat/domain/repositories/chat_repository.dart';

class MarkRoomMessagesAsReadUseCase {
  const new(this.repository);

  final ChatRepository repository;

  Future<void> call({required String roomId}) {
    return repository.markRoomMessagesAsRead(roomId: roomId);
  }
}
