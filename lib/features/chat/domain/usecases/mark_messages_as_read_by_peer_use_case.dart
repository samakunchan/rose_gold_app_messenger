import 'package:rose_gold_app_messenger/features/chat/domain/repositories/chat_repository.dart';

class MarkMessagesAsReadByPeerUseCase {
  const new(this.repository);

  final ChatRepository repository;

  Future<void> call({
    required String roomId,
    required String peerUserId,
    DateTime? readBefore,
  }) {
    return repository.markMessagesAsReadByPeer(
      roomId: roomId,
      peerUserId: peerUserId,
      readBefore: readBefore,
    );
  }
}
