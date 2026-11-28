import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/repositories/chat_repository.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';

class DeleteMessageUseCase {
  const new({required this.repository});

  final ChatRepository repository;

  Future<Either<Failure, void>> call({required String roomId, required String messageId, String? storagePath}) {
    return repository.deleteMessage(roomId: roomId, messageId: messageId, storagePath: storagePath);
  }
}
