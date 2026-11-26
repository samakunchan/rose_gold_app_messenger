import 'package:dart_either/dart_either.dart';
import 'package:flutter/foundation.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/media/domain/repositories/media_repository.dart';

class SaveVideoToGalleryUseCase {
  const new({required this.repository});

  final MediaRepository repository;

  Future<Either<Failure, void>> call({
    required Uint8List bytes,
    String? fileName,
  }) {
    return repository.saveVideoToGallery(bytes: bytes, fileName: fileName);
  }
}
