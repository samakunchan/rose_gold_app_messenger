import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rose_gold_app_messenger/features/chat/data/datasources/chat_crypto_data_source.dart';
import 'package:rose_gold_app_messenger/features/chat/data/datasources/chat_local_data_source.dart';
import 'package:rose_gold_app_messenger/features/chat/data/datasources/chat_media_cache_data_source.dart';
import 'package:rose_gold_app_messenger/features/chat/data/datasources/chat_remote_data_source.dart';
import 'package:rose_gold_app_messenger/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/repositories/chat_repository.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/clear_room_history_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/delete_message_media_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/delete_message_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/download_and_decrypt_media_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/edit_message_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/get_chat_messages_stream_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/get_passphrase_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/get_room_message_mutations_stream_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/get_room_pin_info_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/get_room_reactions_stream_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/initialize_e2ee_keys_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/mark_local_media_as_deleted_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/mark_messages_as_read_by_peer_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/mark_room_messages_as_read_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/regenerate_passphrase_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/rotate_room_key_for_new_member_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/search_messages_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/send_encrypted_message_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/set_room_pinned_message_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/share_room_key_with_security_bot_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/sync_room_message_mutations_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/toggle_message_reaction_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/update_passphrase_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/signals/chat_signals.dart';
import 'package:rose_gold_app_messenger/features/core/database/app_database.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void initChatDI() {
  kGetIt
    /// Data Sources
    ..registerLazySingleton<ChatCryptoDataSource>(
      () => ChatCryptoDataSourceImpl(secureStorage: kGetIt<FlutterSecureStorage>()),
    )
    ..registerLazySingleton<ChatRemoteDataSource>(
      () => ChatRemoteDataSourceImpl(client: kGetIt<SupabaseClient>()),
    )
    ..registerLazySingleton<ChatLocalDataSource>(
      () => ChatLocalDataSourceImpl(database: kGetIt<AppDatabase>()),
    )
    ..registerLazySingleton<ChatMediaCacheDataSource>(
      ChatMediaCacheDataSourceImpl.new,
    )
    /// Repositories
    ..registerLazySingleton<ChatRepository>(
      () => ChatRepositoryImpl(
        remoteDataSource: kGetIt<ChatRemoteDataSource>(),
        cryptoDataSource: kGetIt<ChatCryptoDataSource>(),
        localDataSource: kGetIt<ChatLocalDataSource>(),
        mediaCacheDataSource: kGetIt<ChatMediaCacheDataSource>(),
        supabaseClient: kGetIt<SupabaseClient>(),
        preferences: kGetIt<SharedPreferencesWithCache>(),
      ),
    )
    /// Use Cases
    ..registerLazySingleton<InitializeE2EEKeysUseCase>(
      () => InitializeE2EEKeysUseCase(kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<SendEncryptedMessageUseCase>(
      () => SendEncryptedMessageUseCase(kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<GetChatMessagesStreamUseCase>(
      () => GetChatMessagesStreamUseCase(kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<SearchMessagesUseCase>(
      () => SearchMessagesUseCase(kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<GetPassphraseUseCase>(
      () => GetPassphraseUseCase(kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<UpdatePassphraseUseCase>(
      () => UpdatePassphraseUseCase(kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<RegeneratePassphraseUseCase>(
      () => RegeneratePassphraseUseCase(kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<DownloadAndDecryptMediaUseCase>(
      () => DownloadAndDecryptMediaUseCase(repository: kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<RotateRoomKeyForNewMemberUseCase>(
      () => RotateRoomKeyForNewMemberUseCase(chatRepository: kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<ToggleMessageReactionUseCase>(
      () => ToggleMessageReactionUseCase(kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<GetRoomReactionsStreamUseCase>(
      () => GetRoomReactionsStreamUseCase(kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<MarkRoomMessagesAsReadUseCase>(
      () => MarkRoomMessagesAsReadUseCase(kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<MarkMessagesAsReadByPeerUseCase>(
      () => MarkMessagesAsReadByPeerUseCase(kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<DeleteMessageMediaUseCase>(
      () => DeleteMessageMediaUseCase(repository: kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<MarkLocalMediaAsDeletedUseCase>(
      () => MarkLocalMediaAsDeletedUseCase(repository: kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<GetRoomPinInfoUseCase>(
      () => GetRoomPinInfoUseCase(repository: kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<SetRoomPinnedMessageUseCase>(
      () => SetRoomPinnedMessageUseCase(repository: kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<ClearRoomHistoryUseCase>(
      () => ClearRoomHistoryUseCase(repository: kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<EditMessageUseCase>(
      () => EditMessageUseCase(repository: kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<DeleteMessageUseCase>(
      () => DeleteMessageUseCase(repository: kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<GetRoomMessageMutationsStreamUseCase>(
      () => GetRoomMessageMutationsStreamUseCase(repository: kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<SyncRoomMessageMutationsUseCase>(
      () => SyncRoomMessageMutationsUseCase(repository: kGetIt<ChatRepository>()),
    )
    ..registerLazySingleton<ShareRoomKeyWithSecurityBotUseCase>(
      () => ShareRoomKeyWithSecurityBotUseCase(repository: kGetIt<ChatRepository>()),
    )
    /// Signals
    ..registerLazySingleton<ChatSignals>(
      () => ChatSignals(
        initKeysUseCase: kGetIt<InitializeE2EEKeysUseCase>(),
        sendMessageUseCase: kGetIt<SendEncryptedMessageUseCase>(),
        getMessagesStreamUseCase: kGetIt<GetChatMessagesStreamUseCase>(),
        searchMessagesUseCase: kGetIt<SearchMessagesUseCase>(),
        getPassphraseUseCase: kGetIt<GetPassphraseUseCase>(),
        updatePassphraseUseCase: kGetIt<UpdatePassphraseUseCase>(),
        regeneratePassphraseUseCase: kGetIt<RegeneratePassphraseUseCase>(),
        downloadAndDecryptMediaUseCase: kGetIt<DownloadAndDecryptMediaUseCase>(),
        toggleMessageReactionUseCase: kGetIt<ToggleMessageReactionUseCase>(),
        getRoomReactionsStreamUseCase: kGetIt<GetRoomReactionsStreamUseCase>(),
        markRoomMessagesAsReadUseCase: kGetIt<MarkRoomMessagesAsReadUseCase>(),
        markMessagesAsReadByPeerUseCase: kGetIt<MarkMessagesAsReadByPeerUseCase>(),
        deleteMessageMediaUseCase: kGetIt<DeleteMessageMediaUseCase>(),
        markLocalMediaAsDeletedUseCase: kGetIt<MarkLocalMediaAsDeletedUseCase>(),
        getRoomPinInfoUseCase: kGetIt<GetRoomPinInfoUseCase>(),
        setRoomPinnedMessageUseCase: kGetIt<SetRoomPinnedMessageUseCase>(),
        clearRoomHistoryUseCase: kGetIt<ClearRoomHistoryUseCase>(),
        editMessageUseCase: kGetIt<EditMessageUseCase>(),
        deleteMessageUseCase: kGetIt<DeleteMessageUseCase>(),
        getRoomMessageMutationsStreamUseCase: kGetIt<GetRoomMessageMutationsStreamUseCase>(),
        syncRoomMessageMutationsUseCase: kGetIt<SyncRoomMessageMutationsUseCase>(),
        supabaseClient: kGetIt<SupabaseClient>(),
      ),
    );
}
