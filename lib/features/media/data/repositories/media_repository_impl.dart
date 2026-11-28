import 'package:dart_either/dart_either.dart';
import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/media/data/datasources/media_gallery_data_source.dart';
import 'package:rose_gold_app_messenger/features/media/data/datasources/media_picker_data_source.dart';
import 'package:rose_gold_app_messenger/features/media/data/datasources/media_storage_data_source.dart';
import 'package:rose_gold_app_messenger/features/media/domain/entities/picked_media.dart';
import 'package:rose_gold_app_messenger/features/media/domain/repositories/media_repository.dart';

class MediaRepositoryImpl extends MediaRepository {
  new({
    required this.pickerDataSource,
    required this.storageDataSource,
    required this.galleryDataSource,
  });

  final MediaPickerDataSource pickerDataSource;
  final MediaStorageDataSource storageDataSource;
  final MediaGalleryDataSource galleryDataSource;

  @override
  Future<Either<Failure, PickedMedia?>> pickImageFromCamera({int imageQuality = 85}) async {
    try {
      final PickedMedia? media = await pickerDataSource.pickImageFromCamera(imageQuality: imageQuality);
      return Right<Failure, PickedMedia?>(media);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur pickImageFromCamera: $e\n$stack');
      }
      return const Left<Failure, PickedMedia?>(BadRequestFailure());
    }
  }

  @override
  Future<Either<Failure, PickedMedia?>> pickImageFromGallery({int imageQuality = 85}) async {
    try {
      final PickedMedia? media = await pickerDataSource.pickImageFromGallery(imageQuality: imageQuality);
      return Right<Failure, PickedMedia?>(media);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur pickImageFromGallery: $e\n$stack');
      }
      return const Left<Failure, PickedMedia?>(BadRequestFailure());
    }
  }

  @override
  Future<Either<Failure, PickedMedia?>> pickVideoFromGallery() async {
    try {
      final PickedMedia? media = await pickerDataSource.pickVideoFromGallery();
      return Right<Failure, PickedMedia?>(media);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur pickVideoFromGallery: $e\n$stack');
      }
      return const Left<Failure, PickedMedia?>(BadRequestFailure());
    }
  }

  @override
  Future<Either<Failure, String>> uploadPublicAvatar({
    required Uint8List bytes,
    required String fileExtension,
    String? mimeType,
    String? customPrefix,
  }) async {
    try {
      final String publicUrl = await storageDataSource.uploadPublicAvatar(
        bytes: bytes,
        fileExtension: fileExtension,
        mimeType: mimeType,
        customPrefix: customPrefix,
      );
      return Right<Failure, String>(publicUrl);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur uploadPublicAvatar: $e\n$stack');
      }
      return const Left<Failure, String>(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, void>> deletePublicAvatar({String? customPrefix}) async {
    try {
      await storageDataSource.deletePublicAvatar(customPrefix: customPrefix);
      return const Right<Failure, void>(null);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur deletePublicAvatar: $e\n$stack');
      }
      return const Left<Failure, void>(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, void>> saveImageToGallery({
    required Uint8List bytes,
    String? fileName,
  }) async {
    try {
      await galleryDataSource.saveImageToGallery(bytes: bytes, fileName: fileName);
      return const Right<Failure, void>(null);
    } on GalException catch (e, stack) {
      if (kDebugMode) {
        print('Erreur Gal saveImageToGallery: $e\n$stack');
      }
      return switch (e.type) {
        GalExceptionType.permissionDenied => const Left<Failure, void>(
          ForbiddenFailure(message: 'Accès à la photothèque refusé. Vérifiez les réglages de confidentialité.'),
        ),
        GalExceptionType.notEnoughSpace => const Left<Failure, void>(
          BadRequestFailure(message: 'Espace de stockage insuffisant sur votre appareil.'),
        ),
        GalExceptionType.notSupportedFormat => const Left<Failure, void>(
          BadRequestFailure(message: 'Format d’image non pris en charge par la photothèque.'),
        ),
        GalExceptionType.unexpected => const Left<Failure, void>(
          BadRequestFailure(message: 'Impossible d’enregistrer l’image dans la photothèque.'),
        ),
      };
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur saveImageToGallery: $e\n$stack');
      }
      return const Left<Failure, void>(
        BadRequestFailure(message: 'Impossible d’enregistrer l’image dans la photothèque.'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> saveVideoToGallery({
    required Uint8List bytes,
    String? fileName,
  }) async {
    try {
      await galleryDataSource.saveVideoToGallery(bytes: bytes, fileName: fileName);
      return const Right<Failure, void>(null);
    } on GalException catch (e, stack) {
      if (kDebugMode) {
        print('Erreur Gal saveVideoToGallery: $e\n$stack');
      }
      return switch (e.type) {
        GalExceptionType.permissionDenied => const Left<Failure, void>(
          ForbiddenFailure(message: 'Accès à la photothèque refusé. Vérifiez les réglages de confidentialité.'),
        ),
        GalExceptionType.notEnoughSpace => const Left<Failure, void>(
          BadRequestFailure(message: 'Espace de stockage insuffisant sur votre appareil.'),
        ),
        GalExceptionType.notSupportedFormat => const Left<Failure, void>(
          BadRequestFailure(message: 'Format vidéo non pris en charge par la photothèque.'),
        ),
        GalExceptionType.unexpected => const Left<Failure, void>(
          BadRequestFailure(message: 'Impossible d’enregistrer la vidéo dans la photothèque.'),
        ),
      };
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur saveVideoToGallery: $e\n$stack');
      }
      return const Left<Failure, void>(
        BadRequestFailure(message: 'Impossible d’enregistrer la vidéo dans la photothèque.'),
      );
    }
  }
}
