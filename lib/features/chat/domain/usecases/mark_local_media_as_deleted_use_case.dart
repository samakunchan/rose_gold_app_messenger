import 'package:rose_gold_app_messenger/features/chat/domain/repositories/chat_repository.dart';

class MarkLocalMediaAsDeletedUseCase {
  const new({required this.repository});

  final ChatRepository repository;

  Future<void> call({required String messageId, String? storagePath}) {
    return repository.markLocalMediaAsDeleted(
      messageId: messageId,
      storagePath: storagePath,
    );
  }
}
