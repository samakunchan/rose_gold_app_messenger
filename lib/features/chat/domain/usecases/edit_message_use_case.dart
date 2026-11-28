import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/encrypted_media_attachment.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_reply_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/repositories/chat_repository.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';

class EditMessageUseCase {
  const new({required this.repository});

  final ChatRepository repository;

  Future<Either<Failure, void>> call({
    required String roomId,
    required String messageId,
    required String newPlainText,
    required String keyFingerprint,
    EncryptedMediaAttachment? existingAttachment,
    MessageReplyEntity? existingReplyTo,
  }) {
    return repository.editMessage(
      roomId: roomId,
      messageId: messageId,
      newPlainText: newPlainText,
      keyFingerprint: keyFingerprint,
      existingAttachment: existingAttachment,
      existingReplyTo: existingReplyTo,
    );
  }
}
