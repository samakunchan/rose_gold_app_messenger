import 'dart:convert';

import 'package:dart_either/dart_either.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/media/data/datasources/media_gallery_data_source.dart';
import 'package:rose_gold_app_messenger/features/media/data/datasources/media_picker_data_source.dart';
import 'package:rose_gold_app_messenger/features/media/data/datasources/media_storage_data_source.dart';
import 'package:rose_gold_app_messenger/features/media/data/repositories/media_repository_impl.dart';
import 'package:rose_gold_app_messenger/features/media/domain/entities/picked_media.dart';
import 'package:rose_gold_app_messenger/features/media/domain/repositories/media_repository.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/delete_public_avatar_use_case.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/pick_image_use_case.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/pick_video_use_case.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/save_image_to_gallery_use_case.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/save_video_to_gallery_use_case.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/upload_public_avatar_use_case.dart';

class FakeMediaPickerDataSource extends MediaPickerDataSource {
  @override
  Future<PickedMedia?> pickImageFromCamera({int imageQuality = 85}) async => null;

  @override
  Future<PickedMedia?> pickImageFromGallery({int imageQuality = 85}) async => null;

  @override
  Future<PickedMedia?> pickVideoFromGallery() async => null;
}

class FakeMediaStorageDataSource extends MediaStorageDataSource {
  String? lastDeletedPrefix;
  bool deleteCalled = false;

  @override
  Future<String> uploadPublicAvatar({
    required Uint8List bytes,
    required String fileExtension,
    String? mimeType,
    String? customPrefix,
  }) async => '';

  @override
  Future<void> deletePublicAvatar({String? customPrefix}) async {
    deleteCalled = true;
    lastDeletedPrefix = customPrefix;
  }
}

class FakeMediaGalleryDataSource extends MediaGalleryDataSource {
  GalExceptionType? throwExceptionType;
  Uint8List? savedBytes;
  String? savedFileName;

  @override
  Future<void> saveImageToGallery({required Uint8List bytes, String? fileName}) async {
    if (throwExceptionType != null) {
      throw GalException(
        type: throwExceptionType!,
        platformException: PlatformException(code: throwExceptionType!.code),
        stackTrace: StackTrace.current,
      );
    }
    savedBytes = bytes;
    savedFileName = fileName;
  }

  @override
  Future<void> saveVideoToGallery({required Uint8List bytes, String? fileName}) async {
    if (throwExceptionType != null) {
      throw GalException(
        type: throwExceptionType!,
        platformException: PlatformException(code: throwExceptionType!.code),
        stackTrace: StackTrace.current,
      );
    }
    savedBytes = bytes;
    savedFileName = fileName;
  }
}

class FakeMediaRepository implements MediaRepository {
  PickedMedia? stubPickedMedia;
  String? stubUploadedUrl;
  Failure? stubSaveGalleryFailure;
  Uint8List? lastSavedBytes;
  String? lastSavedFileName;
  bool deleteAvatarCalled = false;
  String? lastDeletedAvatarPrefix;

  @override
  Future<Either<Failure, PickedMedia?>> pickImageFromCamera({int imageQuality = 85}) async {
    return Right<Failure, PickedMedia?>(stubPickedMedia);
  }

  @override
  Future<Either<Failure, PickedMedia?>> pickImageFromGallery({int imageQuality = 85}) async {
    return Right<Failure, PickedMedia?>(stubPickedMedia);
  }

  @override
  Future<Either<Failure, PickedMedia?>> pickVideoFromGallery() async {
    return Right<Failure, PickedMedia?>(stubPickedMedia);
  }

  @override
  Future<Either<Failure, String>> uploadPublicAvatar({
    required Uint8List bytes,
    required String fileExtension,
    String? mimeType,
    String? customPrefix,
  }) async {
    if (stubUploadedUrl != null) {
      return Right<Failure, String>(stubUploadedUrl!);
    }
    return const Left<Failure, String>(ServerFailure());
  }

  @override
  Future<Either<Failure, void>> deletePublicAvatar({String? customPrefix}) async {
    deleteAvatarCalled = true;
    lastDeletedAvatarPrefix = customPrefix;
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, void>> saveImageToGallery({
    required Uint8List bytes,
    String? fileName,
  }) async {
    if (stubSaveGalleryFailure != null) {
      return Left<Failure, void>(stubSaveGalleryFailure!);
    }
    lastSavedBytes = bytes;
    lastSavedFileName = fileName;
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, void>> saveVideoToGallery({
    required Uint8List bytes,
    String? fileName,
  }) async {
    if (stubSaveGalleryFailure != null) {
      return Left<Failure, void>(stubSaveGalleryFailure!);
    }
    lastSavedBytes = bytes;
    lastSavedFileName = fileName;
    return const Right<Failure, void>(null);
  }
}

void main() {
  test('PickedMedia entity computes properties correctly', () {
    final Uint8List fakeBytes = Uint8List.fromList(utf8.encode('image content'));
    final PickedMedia media = PickedMedia(bytes: fakeBytes, fileName: 'avatar.png', fileSize: fakeBytes.length, mimeType: 'image/png');

    expect(media.isImage, isTrue);
    expect(media.isVideo, isFalse);
    expect(media.fileExtension, equals('png'));
  });

  test('PickImageUseCase calls camera or gallery', () async {
    final PickedMedia expected = PickedMedia(
      bytes: Uint8List.fromList(<int>[1, 2, 3]),
      fileName: 'photo.jpg',
      fileSize: 3,
      mimeType: 'image/jpeg',
    );
    final FakeMediaRepository repo = FakeMediaRepository()..stubPickedMedia = expected;

    final PickImageUseCase useCase = PickImageUseCase(repository: repo);
    final Either<Failure, PickedMedia?> result = await useCase(source: ImageSource.gallery);

    expect(result.isRight, isTrue);
    expect(result.getOrNull(), equals(expected));
  });

  test('PickVideoUseCase calls gallery video', () async {
    final PickedMedia expected = PickedMedia(
      bytes: Uint8List.fromList(<int>[4, 5, 6]),
      fileName: 'clip.mp4',
      fileSize: 3,
      mimeType: 'video/mp4',
    );
    final FakeMediaRepository repo = FakeMediaRepository()..stubPickedMedia = expected;

    final PickVideoUseCase useCase = PickVideoUseCase(repository: repo);
    final Either<Failure, PickedMedia?> result = await useCase();

    expect(result.isRight, isTrue);
    expect(result.getOrNull(), equals(expected));
  });

  test('UploadPublicAvatarUseCase returns public URL on success', () async {
    final FakeMediaRepository repo = FakeMediaRepository()
      ..stubUploadedUrl = 'https://supabase.example.com/storage/v1/object/public/avatars/user/avatar.jpg';

    final UploadPublicAvatarUseCase useCase = UploadPublicAvatarUseCase(repository: repo);
    final Either<Failure, String> result = await useCase(
      bytes: Uint8List.fromList(<int>[10, 20]),
      fileExtension: 'jpg',
      customPrefix: 'profile',
    );

    expect(result.isRight, isTrue);
    expect(result.getOrNull(), equals('https://supabase.example.com/storage/v1/object/public/avatars/user/avatar.jpg'));
  });

  test('SaveImageToGalleryUseCase forwards image bytes and fileName on success', () async {
    final FakeMediaRepository repo = FakeMediaRepository();
    final SaveImageToGalleryUseCase useCase = SaveImageToGalleryUseCase(repository: repo);
    final Uint8List imageBytes = Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 0xE0]);

    final Either<Failure, void> result = await useCase(
      bytes: imageBytes,
      fileName: 'vacances.jpg',
    );

    expect(result.isRight, isTrue);
    expect(repo.lastSavedBytes, equals(imageBytes));
    expect(repo.lastSavedFileName, equals('vacances.jpg'));
  });

  test('SaveVideoToGalleryUseCase forwards video bytes and fileName on success', () async {
    final FakeMediaRepository repo = FakeMediaRepository();
    final SaveVideoToGalleryUseCase useCase = SaveVideoToGalleryUseCase(repository: repo);
    final Uint8List videoBytes = Uint8List.fromList(<int>[0x00, 0x00, 0x00, 0x18]);

    final Either<Failure, void> result = await useCase(
      bytes: videoBytes,
      fileName: 'clip.mp4',
    );

    expect(result.isRight, isTrue);
    expect(repo.lastSavedBytes, equals(videoBytes));
    expect(repo.lastSavedFileName, equals('clip.mp4'));
  });

  test('SaveImageToGalleryUseCase returns Failure when gallery permission is denied', () async {
    const ForbiddenFailure expectedFailure = ForbiddenFailure(
      message: 'Accès à la photothèque refusé. Vérifiez les réglages de confidentialité.',
    );
    final FakeMediaRepository repo = FakeMediaRepository()..stubSaveGalleryFailure = expectedFailure;
    final SaveImageToGalleryUseCase useCase = SaveImageToGalleryUseCase(repository: repo);

    final Either<Failure, void> result = await useCase(
      bytes: Uint8List.fromList(<int>[1, 2, 3]),
      fileName: 'secret.png',
    );

    expect(result.isLeft, isTrue);
    result.fold(
      ifLeft: (Failure failure) => expect(failure, equals(expectedFailure)),
      ifRight: (_) => fail('Expected Left(ForbiddenFailure)'),
    );
  });

  test('MediaRepositoryImpl.saveImageToGallery maps GalException types to domain Failures', () async {
    final FakeMediaGalleryDataSource galleryDataSource = FakeMediaGalleryDataSource();
    final MediaRepositoryImpl repository = MediaRepositoryImpl(
      pickerDataSource: FakeMediaPickerDataSource(),
      storageDataSource: FakeMediaStorageDataSource(),
      galleryDataSource: galleryDataSource,
    );
    final Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);

    // 1. Succès
    final Either<Failure, void> okResult = await repository.saveImageToGallery(
      bytes: bytes,
      fileName: 'souvenir.png',
    );
    expect(okResult.isRight, isTrue);
    expect(galleryDataSource.savedBytes, equals(bytes));
    expect(galleryDataSource.savedFileName, equals('souvenir.png'));

    // 2. Permission refusée -> ForbiddenFailure
    galleryDataSource.throwExceptionType = GalExceptionType.permissionDenied;
    final Either<Failure, void> deniedResult = await repository.saveImageToGallery(bytes: bytes);
    expect(deniedResult.isLeft, isTrue);
    deniedResult.fold(
      ifLeft: (Failure failure) => expect(failure, isA<ForbiddenFailure>()),
      ifRight: (_) => fail('Expected ForbiddenFailure'),
    );

    // 3. Espace insuffisant -> BadRequestFailure
    galleryDataSource.throwExceptionType = GalExceptionType.notEnoughSpace;
    final Either<Failure, void> spaceResult = await repository.saveImageToGallery(bytes: bytes);
    expect(spaceResult.isLeft, isTrue);
    spaceResult.fold(
      ifLeft: (Failure failure) => expect(failure, isA<BadRequestFailure>()),
      ifRight: (_) => fail('Expected BadRequestFailure'),
    );
  });

  test('MediaStorageDataSourceImpl.buildAvatarFileName uses fixed deterministic names', () {
    expect(MediaStorageDataSourceImpl.buildAvatarFileName(fileExtension: '.PNG'), equals('avatar.png'));
    expect(MediaStorageDataSourceImpl.buildAvatarFileName(fileExtension: 'jpg'), equals('avatar.jpg'));
    expect(MediaStorageDataSourceImpl.buildAvatarFileName(fileExtension: ''), equals('avatar.jpg'));
    expect(
      MediaStorageDataSourceImpl.buildAvatarFileName(fileExtension: 'webp', customPrefix: 'room_42'),
      equals('room_42.webp'),
    );
  });

  test('MediaStorageDataSourceImpl.selectStaleAvatarPaths cleans old user avatars without touching room avatars', () {
    final List<String> existing = <String>[
      'avatar.png',
      'avatar.jpg',
      '1732781234_999123.jpg',
      'room_42.jpg',
      'room_42_1732781234_111.png',
    ];

    // Remplacement de l'avatar profil par avatar.png : supprime avatar.jpg et l'ancien timestampé, garde les rooms
    final List<String> staleProfile = MediaStorageDataSourceImpl.selectStaleAvatarPaths(
      userId: 'user-1',
      existingFileNames: existing,
      keepFileName: 'avatar.png',
    );
    expect(staleProfile, equals(<String>['user-1/avatar.jpg', 'user-1/1732781234_999123.jpg']));

    // Suppression complète de l'avatar profil : supprime tous les avatars profil, garde les rooms
    final List<String> deleteAllProfile = MediaStorageDataSourceImpl.selectStaleAvatarPaths(
      userId: 'user-1',
      existingFileNames: existing,
      keepFileName: null,
    );
    expect(deleteAllProfile, equals(<String>['user-1/avatar.png', 'user-1/avatar.jpg', 'user-1/1732781234_999123.jpg']));

    // Remplacement de l'avatar du salon room_42 par room_42.jpg : supprime l'ancien room_42_*, garde le profil
    final List<String> staleRoom = MediaStorageDataSourceImpl.selectStaleAvatarPaths(
      userId: 'user-1',
      existingFileNames: existing,
      keepFileName: 'room_42.jpg',
      customPrefix: 'room_42',
    );
    expect(staleRoom, equals(<String>['user-1/room_42_1732781234_111.png']));
  });

  test('DeletePublicAvatarUseCase delegates to repository', () async {
    final FakeMediaRepository repo = FakeMediaRepository();
    final DeletePublicAvatarUseCase useCase = DeletePublicAvatarUseCase(repository: repo);

    final Either<Failure, void> result = await useCase();

    expect(result.isRight, isTrue);
    expect(repo.deleteAvatarCalled, isTrue);
    expect(repo.lastDeletedAvatarPrefix, isNull);
  });
}
