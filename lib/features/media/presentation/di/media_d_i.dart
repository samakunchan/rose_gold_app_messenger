import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/media/data/datasources/media_gallery_data_source.dart';
import 'package:rose_gold_app_messenger/features/media/data/datasources/media_picker_data_source.dart';
import 'package:rose_gold_app_messenger/features/media/data/datasources/media_storage_data_source.dart';
import 'package:rose_gold_app_messenger/features/media/data/repositories/media_repository_impl.dart';
import 'package:rose_gold_app_messenger/features/media/domain/repositories/media_repository.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/delete_public_avatar_use_case.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/pick_image_use_case.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/pick_video_use_case.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/save_image_to_gallery_use_case.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/save_video_to_gallery_use_case.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/upload_public_avatar_use_case.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void initMediaDI() {
  kGetIt
    /// Data sources
    ..registerLazySingleton<MediaPickerDataSource>(MediaPickerDataSourceImpl.new)
    ..registerLazySingleton<MediaGalleryDataSource>(MediaGalleryDataSourceImpl.new)
    ..registerLazySingleton<MediaStorageDataSource>(
      () => MediaStorageDataSourceImpl(client: kGetIt<SupabaseClient>()),
    )
    /// Repository
    ..registerLazySingleton<MediaRepository>(
      () => MediaRepositoryImpl(
        pickerDataSource: kGetIt<MediaPickerDataSource>(),
        storageDataSource: kGetIt<MediaStorageDataSource>(),
        galleryDataSource: kGetIt<MediaGalleryDataSource>(),
      ),
    )
    /// Use cases
    ..registerLazySingleton<PickImageUseCase>(
      () => PickImageUseCase(repository: kGetIt<MediaRepository>()),
    )
    ..registerLazySingleton<PickVideoUseCase>(
      () => PickVideoUseCase(repository: kGetIt<MediaRepository>()),
    )
    ..registerLazySingleton<SaveImageToGalleryUseCase>(
      () => SaveImageToGalleryUseCase(repository: kGetIt<MediaRepository>()),
    )
    ..registerLazySingleton<SaveVideoToGalleryUseCase>(
      () => SaveVideoToGalleryUseCase(repository: kGetIt<MediaRepository>()),
    )
    ..registerLazySingleton<UploadPublicAvatarUseCase>(
      () => UploadPublicAvatarUseCase(repository: kGetIt<MediaRepository>()),
    )
    ..registerLazySingleton<DeletePublicAvatarUseCase>(
      () => DeletePublicAvatarUseCase(repository: kGetIt<MediaRepository>()),
    );
}
