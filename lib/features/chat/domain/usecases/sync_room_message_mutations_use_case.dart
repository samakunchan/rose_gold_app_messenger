import 'package:rose_gold_app_messenger/features/chat/domain/repositories/chat_repository.dart';

class SyncRoomMessageMutationsUseCase {
  const new({required this.repository});

  final ChatRepository repository;

  Future<void> call({required String roomId, required List<Map<String, dynamic>> mutationRows}) {
    return repository.syncRoomMessageMutations(roomId: roomId, mutationRows: mutationRows);
  }
}
