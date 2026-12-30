import 'dart:async';
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:dart_either/dart_either.dart';
import 'package:flutter/foundation.dart';
import 'package:rose_gold_app_messenger/features/chat/data/datasources/chat_crypto_data_source.dart';
import 'package:rose_gold_app_messenger/features/chat/data/datasources/chat_local_data_source.dart';
import 'package:rose_gold_app_messenger/features/chat/data/datasources/chat_media_cache_data_source.dart';
import 'package:rose_gold_app_messenger/features/chat/data/datasources/chat_remote_data_source.dart';
import 'package:rose_gold_app_messenger/features/chat/data/models/message_model.dart';
import 'package:rose_gold_app_messenger/features/chat/data/models/user_public_key_model.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/encrypted_media_attachment.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_reply_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/pinned_message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/repositories/chat_repository.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/params.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ChatRepositoryImpl extends ChatRepository {
  new({
    required this.remoteDataSource,
    required this.cryptoDataSource,
    required this.localDataSource,
    required this.mediaCacheDataSource,
    required this.supabaseClient,
    required this.preferences,
  });

  static const String _clearedTimestampsKey = 'chat_cleared_timestamps';

  final ChatRemoteDataSource remoteDataSource;
  final ChatCryptoDataSource cryptoDataSource;
  final ChatLocalDataSource localDataSource;
  final ChatMediaCacheDataSource mediaCacheDataSource;
  final SupabaseClient supabaseClient;
  final SharedPreferencesWithCache preferences;
  final Set<String> _botSharedEpochFingerprints = <String>{};

  String get _currentUserId => supabaseClient.auth.currentUser?.id ?? '';

  @override
  Future<Either<Failure, void>> initializeAndPublishKeys() async {
    try {
      final String userId = _currentUserId;
      if (userId.isEmpty) {
        return const Right<Failure, void>(null);
      }

      await cryptoDataSource.initLocalKeys(userId: userId);
      final String publicKey = await cryptoDataSource.getPublicKeyBase64(userId: userId);
      final String fingerprint = await cryptoDataSource.getKeyFingerprint(userId: userId);

      await remoteDataSource.publishPublicKey(
        publicKey: publicKey,
        fingerprint: fingerprint,
      );

      return const Right<Failure, void>(null);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur initializeAndPublishKeys: $e\n$stack');
      }
      return const Left<Failure, void>(CryptoFailure());
    }
  }

  @override
  Future<Either<Failure, String>> getLocalPublicKey() async {
    try {
      final String userId = _currentUserId;
      final String publicKey = await cryptoDataSource.getPublicKeyBase64(userId: userId);
      return Right<Failure, String>(publicKey);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur getLocalPublicKey: $e\n$stack');
      }
      return const Left<Failure, String>(CryptoFailure());
    }
  }

  @override
  Future<Either<Failure, String?>> getPeerPublicKey({required String userId}) async {
    try {
      final UserPublicKeyModel? model = await remoteDataSource.getPeerPublicKey(userId: userId);
      return Right<Failure, String?>(model?.publicKey);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur getPeerPublicKey: $e\n$stack');
      }
      return const Left<Failure, String?>(ChatFailure());
    }
  }

  Future<SecretKey> _getOrEnsureRoomKey({
    required String userId,
    required String roomId,
    String? peerPublicKeyBase64,
  }) async {
    await cryptoDataSource.initLocalKeys(userId: userId);

    // 1. Tenter de récupérer la clé de salon la plus récente sur Supabase pour cet utilisateur
    final Map<String, dynamic>? latestRow = await remoteDataSource.getLatestRoomKeyForUser(
      roomId: roomId,
      userId: userId,
    );

    if (latestRow != null) {
      final String rowFp = (latestRow['key_fingerprint'] as String?) ?? '';
      final String? rowCreatedRaw = latestRow['created_at'] as String?;
      final DateTime? rowCreatedAt = rowCreatedRaw != null ? DateTime.tryParse(rowCreatedRaw)?.toUtc() : null;
      final ({DateTime? joinedAt, DateTime? updatedAt})? memberTimestamps = await remoteDataSource.getMemberTimestamps(
        roomId: roomId,
        userId: userId,
      );
      final DateTime? myJoinedAt = memberTimestamps?.joinedAt;
      final DateTime? memberUpdatedAt = memberTimestamps?.updatedAt;

      // Vérifier si la composition du salon a changé (arrivée ou départ/exclusion) depuis la création de cette clé
      if (rowFp.isNotEmpty) {
        final List<String> existingUserIds = await remoteDataSource.getExistingRoomKeyUserIds(roomId: roomId, fingerprint: rowFp);
        final Map<String, String> allMembers = await remoteDataSource.getRoomMembersPublicKeys(roomId: roomId);
        final bool hasNewMemberWithoutKey = allMembers.keys.any((String memberId) => !existingUserIds.contains(memberId));
        final bool hasDepartedMemberWithKey = existingUserIds.any((String keyUserId) => !allMembers.containsKey(keyUserId));
        final bool membershipChangedAfterKey =
            rowCreatedAt != null && memberUpdatedAt != null && rowCreatedAt.isBefore(memberUpdatedAt.subtract(const Duration(seconds: 2)));
        final bool keyOlderThanMyJoin =
            rowCreatedAt != null && myJoinedAt != null && rowCreatedAt.isBefore(myJoinedAt.subtract(const Duration(seconds: 2)));

        if (hasNewMemberWithoutKey || hasDepartedMemberWithKey || membershipChangedAfterKey || keyOlderThanMyJoin) {
          // Rotation automatique pour la nouvelle époque (Backward & Forward Secrecy)
          final SecretKey rotatedKey = await cryptoDataSource.generateAndStoreRoomKey(userId: userId, roomId: roomId);
          final String rotatedFp = await cryptoDataSource.getSecretKeyFingerprint(rotatedKey);
          await _distributeRoomKey(userId: userId, roomId: roomId, roomKey: rotatedKey, fingerprint: rotatedFp);
          return rotatedKey;
        }

        final SecretKey? localKey = await cryptoDataSource.getRoomKey(userId: userId, roomId: roomId, fingerprint: rowFp);

        if (localKey != null) {
          return localKey;
        }
      }

      final String encryptedKey = latestRow['encrypted_key'] as String;
      final String nonce = latestRow['nonce'] as String;
      final String senderId = latestRow['sender_id'] as String;

      final String senderPubKey = senderId == userId
          ? await cryptoDataSource.getPublicKeyBase64(userId: userId)
          : (await remoteDataSource.getPeerPublicKey(userId: senderId))?.publicKey ?? '';

      if (senderPubKey.isNotEmpty) {
        final SecretKey pairwiseKey = await cryptoDataSource.deriveSharedKey(userId: userId, peerPublicKeyBase64: senderPubKey, roomId: roomId);

        final SecretKey roomKey = await cryptoDataSource.decryptRoomKey(
          userId: userId,
          encryptedKeyBase64: encryptedKey,
          nonceBase64: nonce,
          pairwiseKey: pairwiseKey,
          roomId: roomId,
          fingerprint: rowFp.isNotEmpty ? rowFp : null,
        );

        return roomKey;
      }
    }

    // 2. Aucune clé existante trouvée sur le serveur pour cet utilisateur : générer une nouvelle clé de salon et la distribuer à tous les membres actuels
    final SecretKey newRoomKey = await cryptoDataSource.generateAndStoreRoomKey(userId: userId, roomId: roomId);
    final String fp = await cryptoDataSource.getSecretKeyFingerprint(newRoomKey);
    await _distributeRoomKey(userId: userId, roomId: roomId, roomKey: newRoomKey, fingerprint: fp);
    return newRoomKey;
  }

  Future<void> _distributeRoomKey({
    required String userId,
    required String roomId,
    required SecretKey roomKey,
    required String fingerprint,
  }) async {
    try {
      final Map<String, String> membersPublicKeys = await remoteDataSource.getRoomMembersPublicKeys(roomId: roomId);
      if (!membersPublicKeys.containsKey(userId)) {
        final String myKey = await cryptoDataSource.getPublicKeyBase64(userId: userId);
        membersPublicKeys[userId] = myKey;
      }

      final List<Map<String, dynamic>> rowsToUpsert = <Map<String, dynamic>>[];
      for (final MapEntry<String, String> entry in membersPublicKeys.entries) {
        final String memberId = entry.key;
        final String memberPubKey = entry.value;

        final SecretKey pairwiseKey = await cryptoDataSource.deriveSharedKey(userId: userId, peerPublicKeyBase64: memberPubKey, roomId: roomId);

        final ({String encryptedKey, String nonce}) encrypted = await cryptoDataSource.encryptRoomKey(
          roomKey: roomKey,
          pairwiseKey: pairwiseKey,
        );

        rowsToUpsert.add(<String, dynamic>{
          'room_id': roomId,
          'user_id': memberId,
          'sender_id': userId,
          'encrypted_key': encrypted.encryptedKey,
          'nonce': encrypted.nonce,
          'key_fingerprint': fingerprint,
        });
      }

      if (rowsToUpsert.isNotEmpty) {
        await remoteDataSource.saveRoomKeys(roomKeys: rowsToUpsert);
      }
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur _distributeRoomKey: $e');
      }
    }
  }

  Future<SecretKey> _syncRoomBotKeyBeforeSend({
    required String userId,
    required String roomId,
    required SecretKey currentKey,
  }) async {
    final String currentFp = await cryptoDataSource.getSecretKeyFingerprint(currentKey);
    final String epochTag = '$roomId:$currentFp';
    final bool botEnabled = await remoteDataSource.isRoomSecurityBotEnabled(roomId: roomId);

    if (botEnabled) {
      // Toujours vérifier sur le serveur que room_bot_keys possède bien la clé (car le serveur purge
      // room_bot_keys à chaque désactivation auto ou manuelle du bot, même si _botSharedEpochFingerprints l'avait en RAM).
      final bool alreadyStored = await remoteDataSource.hasRoomBotKey(
        roomId: roomId,
        fingerprint: currentFp,
      );
      if (!alreadyStored) {
        final String? botPubKey = await remoteDataSource.getSecurityBotPublicKey();
        if (botPubKey != null && botPubKey.isNotEmpty) {
          final String senderPubKey = await cryptoDataSource.getPublicKeyBase64(userId: userId);
          final SecretKey pairwiseKey = await cryptoDataSource.deriveSharedKey(
            userId: userId,
            peerPublicKeyBase64: botPubKey,
            roomId: roomId,
          );
          final ({String encryptedKey, String nonce}) encrypted = await cryptoDataSource.encryptRoomKey(
            roomKey: currentKey,
            pairwiseKey: pairwiseKey,
          );
          await remoteDataSource.saveRoomBotKey(
            roomId: roomId,
            fingerprint: currentFp,
            senderPublicKey: senderPubKey,
            encryptedKey: encrypted.encryptedKey,
            nonce: encrypted.nonce,
          );
        }
      }
      _botSharedEpochFingerprints.add(epochTag);
      return currentKey;
    }

    // Si le bot vient d'être désactivé (manuellement ou auto-désactivé) et connaissait cette époque,
    // on effectue une rotation de clé pour les membres humains uniquement (Forward Secrecy).
    if (_botSharedEpochFingerprints.contains(epochTag)) {
      _botSharedEpochFingerprints.remove(epochTag);
      final SecretKey rotatedKey = await cryptoDataSource.generateAndStoreRoomKey(
        userId: userId,
        roomId: roomId,
      );
      final String rotatedFp = await cryptoDataSource.getSecretKeyFingerprint(rotatedKey);
      await _distributeRoomKey(
        userId: userId,
        roomId: roomId,
        roomKey: rotatedKey,
        fingerprint: rotatedFp,
      );
      return rotatedKey;
    }

    return currentKey;
  }

  @override
  Future<Either<Failure, MessageEntity>> sendEncryptedMessage({required SendEncryptedMessageParams params}) async {
    try {
      final String userId = _currentUserId;

      final SecretKey baseRoomKey = await _getOrEnsureRoomKey(
        userId: userId,
        roomId: params.roomId,
        peerPublicKeyBase64: params.peerPublicKeyBase64,
      );
      final SecretKey secretKey = await _syncRoomBotKeyBeforeSend(
        userId: userId,
        roomId: params.roomId,
        currentKey: baseRoomKey,
      );

      EncryptedMediaAttachment? attachment;
      String payloadToEncrypt = params.plainText;

      // 1. Chiffrement hybride du fichier média si présent
      if (params.mediaBytes != null && params.mediaBytes!.isNotEmpty) {
        final String fileExtension = params.mediaFileName?.split('.').last ?? 'bin';
        final ({Uint8List encryptedBytes, String fileKeyBase64, String nonceBase64}) mediaEncrypted = await cryptoDataSource.encryptMediaFile(
          params.mediaBytes!,
        );

        final String storagePath = await remoteDataSource.uploadEncryptedMedia(
          encryptedBytes: mediaEncrypted.encryptedBytes,
          fileExtension: fileExtension,
        );

        // Mettre en cache disque local immédiatement (l'expéditeur n'aura jamais à re-télécharger son média)
        await mediaCacheDataSource.saveEncryptedMedia(
          storagePath: storagePath,
          encryptedBytes: mediaEncrypted.encryptedBytes,
        );
        unawaited(
          remoteDataSource.registerEphemeralMedia(roomId: params.roomId, storagePath: storagePath),
        );

        attachment = EncryptedMediaAttachment(
          storagePath: storagePath,
          fileKeyBase64: mediaEncrypted.fileKeyBase64,
          nonceBase64: mediaEncrypted.nonceBase64,
          fileName: params.mediaFileName ?? 'attachment.$fileExtension',
          fileSize: params.mediaBytes!.length,
          mimeType: params.mediaMimeType ?? 'application/octet-stream',
        );
      }

      if (attachment != null || params.replyTo != null) {
        payloadToEncrypt = jsonEncode(<String, dynamic>{
          'text': params.plainText,
          if (attachment != null) 'attachment': attachment.toJson(),
          if (params.replyTo != null) 'reply_to': params.replyTo!.toJson(),
        });
      }

      // 2. Chiffrement E2EE de l'enveloppe
      final ({String ciphertext, String fingerprint, String nonce}) encrypted = await cryptoDataSource.encrypt(
        userId: userId,
        plainText: payloadToEncrypt,
        secretKey: secretKey,
      );

      final String roomKeyFp = await cryptoDataSource.getSecretKeyFingerprint(secretKey);

      final MessageModel created = await remoteDataSource.sendMessage(
        roomId: params.roomId,
        ciphertext: encrypted.ciphertext,
        nonce: encrypted.nonce,
        fingerprint: roomKeyFp,
        mediaUrl: params.mediaUrl,
      );

      final Map<String, ({String username, String? avatarUrl})> myProfileMap = await remoteDataSource.getProfilesByUserIds(
        userIds: <String>[userId],
      );
      final ({String username, String? avatarUrl})? myProfile = myProfileMap[userId];

      final MessageEntity entity = MessageEntity(
        id: created.id,
        roomId: created.roomId,
        senderId: created.senderId,
        decryptedContent: params.plainText,
        keyFingerprint: created.keyFingerprint,
        createdAt: created.createdAt,
        senderUsername: myProfile?.username,
        senderAvatarUrl: myProfile?.avatarUrl,
        mediaUrl: created.mediaUrl,
        attachment: attachment,
        readBy: created.readBy,
        replyTo: params.replyTo,
      );

      unawaited(localDataSource.saveMessage(entity));

      return Right<Failure, MessageEntity>(entity);
    } on PostgrestException catch (e) {
      return Left<Failure, MessageEntity>(ChatFailure(message: e.message));
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur sendEncryptedMessage: $e\n$stack');
      }
      return const Left<Failure, MessageEntity>(ChatFailure());
    }
  }

  @override
  Stream<Either<Failure, List<MessageEntity>>> getChatMessagesStream({required GetChatMessagesStreamParams params}) {
    late final StreamController<Either<Failure, List<MessageEntity>>> controller;
    StreamSubscription<List<MessageEntity>>? localSub;
    StreamSubscription<List<MessageModel>>? remoteSub;

    controller = StreamController<Either<Failure, List<MessageEntity>>>(
      onListen: () {
        // 1. Émettre immédiatement le contenu de la base locale Drift (Source de vérité)
        localSub = localDataSource
            .watchRoomMessages(roomId: params.roomId)
            .listen(
              (List<MessageEntity> messages) {
                if (!controller.isClosed) {
                  controller.add(Right<Failure, List<MessageEntity>>(messages));
                }
              },
              onError: (Object error) {
                if (!controller.isClosed) {
                  controller.add(const Left<Failure, List<MessageEntity>>(ChatFailure()));
                }
              },
            );

        // 2. Écouter la boîte aux lettres temporaire Supabase en arrière-plan
        remoteSub = remoteDataSource
            .messagesStream(roomId: params.roomId)
            .listen(
              (List<MessageModel> models) {
                unawaited(_ingestRemoteMessages(params: params, models: models));
              },
              onError: (Object error) {
                if (kDebugMode) {
                  print('Erreur écoute relais Supabase: $error');
                }
              },
            );

        // 3. Synchroniser les accusés de lecture passés des pairs
        unawaited(_syncPeersReadReceipts(roomId: params.roomId));
      },
      onCancel: () async {
        await localSub?.cancel();
        await remoteSub?.cancel();
      },
    );

    return controller.stream;
  }

  Future<void> _ingestRemoteMessages({
    required GetChatMessagesStreamParams params,
    required List<MessageModel> models,
  }) async {
    if (models.isEmpty) {
      return;
    }

    try {
      final String userId = _currentUserId;

      // 1. Charger le cache local Drift
      final List<MessageEntity> cachedList = await localDataSource.getRoomMessages(roomId: params.roomId);
      final Map<String, MessageEntity> cachedMap = <String, MessageEntity>{
        for (final MessageEntity m in cachedList) m.id: m,
      };

      // 2. Construire l'ensemble ordonné des clés publiques candidates pour ce salon
      final Set<String> candidatePeerKeys = <String>{};

      if (params.peerPublicKeyBase64 != null) {
        candidatePeerKeys.add(params.peerPublicKeyBase64!);
      }

      // a) Membres actifs du salon
      final List<String> activePeerKeys = await remoteDataSource.getActiveRoomPeerPublicKeys(roomId: params.roomId);
      candidatePeerKeys.addAll(activePeerKeys);

      // b) Expéditeurs des messages du salon (même ceux qui ont quitté le salon)
      final List<String> senderUserIds = models.map((MessageModel m) => m.senderId).where((String id) => id != userId).toSet().toList();
      final List<String> senderKeys = await remoteDataSource.getPublicKeysByUserIds(userIds: senderUserIds);
      candidatePeerKeys.addAll(senderKeys);

      // c) Clés mémorisées dans l'historique local du salon
      final List<String> rememberedKeys = await cryptoDataSource.getRememberedRoomPeerKeys(
        userId: userId,
        roomId: params.roomId,
      );
      candidatePeerKeys.addAll(rememberedKeys);

      // Mémoriser toutes les nouvelles clés de pairs découvertes pour ce salon
      for (final String peerKey in candidatePeerKeys) {
        unawaited(
          cryptoDataSource.rememberRoomPeerKey(
            userId: userId,
            roomId: params.roomId,
            peerPublicKeyBase64: peerKey,
          ),
        );
      }

      // d) Clé personnelle (pour les messages écrits quand on était seul)
      final String selfKey = await cryptoDataSource.getPublicKeyBase64(userId: userId);
      candidatePeerKeys.add(selfKey);

      // 3. Obtenir toutes les clés de salon connues ou disponibles pour cet utilisateur
      final Map<String, SecretKey> roomKeysByFingerprint = <String, SecretKey>{};
      SecretKey? latestRoomKey;
      try {
        final List<Map<String, dynamic>> userRoomKeyRows = await remoteDataSource.getRoomKeysForUser(
          roomId: params.roomId,
          userId: userId,
        );

        for (final Map<String, dynamic> row in userRoomKeyRows) {
          try {
            final String? rowFp = row['key_fingerprint'] as String?;
            SecretKey? k;

            if (rowFp != null && rowFp.isNotEmpty) {
              k = await cryptoDataSource.getRoomKey(
                userId: userId,
                roomId: params.roomId,
                fingerprint: rowFp,
              );
            }

            if (k == null) {
              final String encryptedKey = row['encrypted_key'] as String;
              final String nonce = row['nonce'] as String;
              final String senderId = row['sender_id'] as String;

              final String senderPubKey = senderId == userId
                  ? await cryptoDataSource.getPublicKeyBase64(userId: userId)
                  : (await remoteDataSource.getPeerPublicKey(userId: senderId))?.publicKey ?? '';

              if (senderPubKey.isNotEmpty) {
                final SecretKey pairwiseKey = await cryptoDataSource.deriveSharedKey(
                  userId: userId,
                  peerPublicKeyBase64: senderPubKey,
                  roomId: params.roomId,
                );

                k = await cryptoDataSource.decryptRoomKey(
                  userId: userId,
                  encryptedKeyBase64: encryptedKey,
                  nonceBase64: nonce,
                  pairwiseKey: pairwiseKey,
                  roomId: params.roomId,
                  fingerprint: rowFp,
                );
              }
            }

            if (k != null) {
              final String fp = (rowFp != null && rowFp.isNotEmpty) ? rowFp : await cryptoDataSource.getSecretKeyFingerprint(k);
              roomKeysByFingerprint[fp] = k;
              latestRoomKey = k;
            }
          } on Exception catch (e) {
            if (kDebugMode) {
              print('Erreur déchiffrement d‘une clé de salon: $e');
            }
          }
        }

        if (latestRoomKey == null) {
          latestRoomKey = await _getOrEnsureRoomKey(
            userId: userId,
            roomId: params.roomId,
            peerPublicKeyBase64: params.peerPublicKeyBase64,
          );
          final String fp = await cryptoDataSource.getSecretKeyFingerprint(latestRoomKey);
          roomKeysByFingerprint[fp] = latestRoomKey;
        }
      } on Exception catch (e) {
        if (kDebugMode) {
          print('Erreur récupération roomKeys: $e');
        }
      }

      // 4. Dériver les SecretKeys bilatérales correspondantes (Rétrocompatibilité)
      final List<SecretKey> candidateSecretKeys = <SecretKey>[];
      for (final String peerKey in candidatePeerKeys) {
        final SecretKey sk = await cryptoDataSource.deriveSharedKey(
          userId: userId,
          peerPublicKeyBase64: peerKey,
          roomId: params.roomId,
        );
        candidateSecretKeys.add(sk);
      }

      // 5. Récupérer les profils (username + avatar_url) de tous les expéditeurs
      final List<String> allSenderIds = models.map((MessageModel m) => m.senderId).toSet().toList();
      final Map<String, ({String username, String? avatarUrl})> profilesByUserId = await remoteDataSource.getProfilesByUserIds(
        userIds: allSenderIds,
      );

      // 6. Déchiffrer uniquement les messages appartenant aux époques où l'utilisateur était présent
      final List<MessageEntity> newlyDecrypted = <MessageEntity>[];
      bool hasUnreadFromPeers = false;
      final DateTime? clearedAt = _getClearedAt(userId: userId, roomId: params.roomId);

      for (final MessageModel model in models) {
        if (clearedAt != null) {
          final DateTime? msgDate = DateTime.tryParse(model.createdAt)?.toUtc();
          if (msgDate != null && !msgDate.isAfter(clearedAt)) {
            continue;
          }
        }

        // Ignorer tout message d'une époque pour laquelle l'utilisateur ne possède pas la clé
        final bool hasEpochKey = roomKeysByFingerprint.containsKey(model.keyFingerprint) || model.senderId == userId;
        if (!hasEpochKey) {
          continue;
        }

        if (model.senderId != userId && !model.readBy.contains(userId)) {
          hasUnreadFromPeers = true;
        }

        final ({String username, String? avatarUrl})? senderProfile = profilesByUserId[model.senderId];

        // Vérifier si le message est déjà en cache local
        if (cachedMap.containsKey(model.id)) {
          final MessageEntity cachedEntity = cachedMap[model.id]!;
          final bool isCorrupted = cachedEntity.decryptedContent.startsWith('{') && cachedEntity.decryptedContent.contains('"text"');
          if (!cachedEntity.decryptedContent.contains('🔒') && !isCorrupted) {
            // Mettre à jour readBy ou le profil si changement
            final bool readByChanged = !setEquals(cachedEntity.readBy.toSet(), model.readBy.toSet());
            final bool profileChanged = senderProfile?.username != null && cachedEntity.senderUsername != senderProfile?.username;

            if (readByChanged || profileChanged) {
              final MessageEntity updated = MessageEntity(
                id: cachedEntity.id,
                roomId: cachedEntity.roomId,
                senderId: cachedEntity.senderId,
                decryptedContent: cachedEntity.decryptedContent,
                keyFingerprint: cachedEntity.keyFingerprint,
                createdAt: cachedEntity.createdAt,
                senderUsername: senderProfile?.username ?? cachedEntity.senderUsername,
                senderAvatarUrl: senderProfile?.avatarUrl ?? cachedEntity.senderAvatarUrl,
                mediaUrl: cachedEntity.mediaUrl,
                attachment: cachedEntity.attachment,
                readBy: model.readBy,
                reactions: cachedEntity.reactions,
                replyTo: cachedEntity.replyTo,
                isEdited: cachedEntity.isEdited,
                isDeleted: cachedEntity.isDeleted,
              );
              newlyDecrypted.add(updated);
            }
            continue;
          }
        }

        String? decryptedPayload;

        // Essai 1 : Déchiffrement direct par correspondance exacte d'empreinte de clé
        final SecretKey? matchingRoomKey = roomKeysByFingerprint[model.keyFingerprint];
        if (matchingRoomKey != null) {
          try {
            decryptedPayload = await cryptoDataSource.decrypt(
              ciphertextBase64: model.ciphertext,
              nonceBase64: model.nonce,
              secretKey: matchingRoomKey,
            );
          } on Exception {
            // Échec si altération ou clé incorrecte
          }
        }

        // Essai 2 : Déchiffrement avec toutes les autres clés de salon connues
        if (decryptedPayload == null) {
          for (final SecretKey rk in roomKeysByFingerprint.values) {
            if (rk == matchingRoomKey) continue;
            try {
              decryptedPayload = await cryptoDataSource.decrypt(
                ciphertextBase64: model.ciphertext,
                nonceBase64: model.nonce,
                secretKey: rk,
              );
              break;
            } on Exception {
              // Tenter la clé suivante
            }
          }
        }

        // Essai 3 : Rétrocompatibilité avec les clés bilatérales candidates
        if (decryptedPayload == null) {
          for (final SecretKey sk in candidateSecretKeys) {
            try {
              decryptedPayload = await cryptoDataSource.decrypt(
                ciphertextBase64: model.ciphertext,
                nonceBase64: model.nonce,
                secretKey: sk,
              );
              break;
            } on Exception {
              // Échec normal pour une mauvaise clé : continuer vers la clé candidate suivante
            }
          }
        }

        if (decryptedPayload == null) {
          continue;
        }

        String finalText = decryptedPayload;
        EncryptedMediaAttachment? attachment;
        MessageReplyEntity? replyTo;

        try {
          final dynamic decoded = jsonDecode(decryptedPayload);
          if (decoded is Map) {
            final Map<String, dynamic> map = Map<String, dynamic>.from(decoded);
            if (map.containsKey('text')) {
              final dynamic textVal = map['text'];
              finalText = textVal is String ? textVal : '';
            }
            if (map.containsKey('attachment')) {
              final dynamic rawAttachment = map['attachment'];
              if (rawAttachment is Map) {
                attachment = EncryptedMediaAttachment.fromJson(Map<String, dynamic>.from(rawAttachment));
              }
            }
            if (map.containsKey('reply_to')) {
              final dynamic rawReply = map['reply_to'];
              if (rawReply is Map) {
                replyTo = MessageReplyEntity.fromJson(Map<String, dynamic>.from(rawReply));
              }
            }
          }
        } on Exception {
          // Format de message texte brut classique (rétro-compatible)
        }

        final MessageEntity entity = MessageEntity(
          id: model.id,
          roomId: model.roomId,
          senderId: model.senderId,
          decryptedContent: finalText,
          keyFingerprint: model.keyFingerprint,
          createdAt: model.createdAt,
          senderUsername: senderProfile?.username,
          senderAvatarUrl: senderProfile?.avatarUrl,
          mediaUrl: model.mediaUrl,
          attachment: attachment,
          readBy: model.readBy,
          replyTo: replyTo,
        );

        newlyDecrypted.add(entity);
      }

      // Marquer comme lus en temps réel les nouveaux messages reçus dans ce salon sur le serveur
      if (hasUnreadFromPeers) {
        unawaited(remoteDataSource.markRoomMessagesAsRead(roomId: params.roomId));
      }

      // Sauvegarder uniquement les messages déchiffrés avec succès dans Drift
      if (newlyDecrypted.isNotEmpty) {
        await localDataSource.saveMessages(newlyDecrypted);
      }
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur _ingestRemoteMessages: $e\n$stack');
      }
    }
  }

  @override
  Future<Either<Failure, Uint8List>> downloadAndDecryptMedia({
    required EncryptedMediaAttachment attachment,
  }) async {
    if (attachment.isDeleted) {
      return const Left<Failure, Uint8List>(NotFoundFailure(message: 'Média supprimé par son propriétaire'));
    }
    try {
      // 1. Vérifier d'abord le cache disque local chiffré (Local-First)
      Uint8List? encryptedBytes = await mediaCacheDataSource.readEncryptedMedia(
        storagePath: attachment.storagePath,
      );
      final bool fromLocalCache = encryptedBytes != null;

      // 2. Sinon télécharger depuis la boîte aux lettres éphémère Supabase Storage et sauvegarder sur disque
      if (encryptedBytes == null) {
        encryptedBytes = await remoteDataSource.downloadEncryptedMedia(
          storagePath: attachment.storagePath,
        );
        await mediaCacheDataSource.saveEncryptedMedia(
          storagePath: attachment.storagePath,
          encryptedBytes: encryptedBytes,
        );
      }

      // 3. Déchiffrer en mémoire
      final Uint8List decryptedBytes = await cryptoDataSource.decryptMediaFile(
        encryptedBytes: encryptedBytes,
        fileKeyBase64: attachment.fileKeyBase64,
        nonceBase64: attachment.nonceBase64,
      );

      // 4. Accuser réception du téléchargement et purger le fichier du serveur si tous les membres l'ont reçu
      if (!fromLocalCache) {
        unawaited(_acknowledgeAndPurgeRemoteMedia(storagePath: attachment.storagePath));
      }

      return Right<Failure, Uint8List>(decryptedBytes);
    } on StorageException catch (e, stack) {
      if (kDebugMode) {
        print('Erreur Storage downloadAndDecryptMedia: $e\n$stack');
      }
      final String lowerMsg = e.message.toLowerCase();
      if (e.statusCode == '404' || e.statusCode == '400' || lowerMsg.contains('not found')) {
        return const Left<Failure, Uint8List>(NotFoundFailure(message: 'Média supprimé par son propriétaire'));
      }
      return const Left<Failure, Uint8List>(ServerFailure());
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur downloadAndDecryptMedia: $e\n$stack');
      }
      return const Left<Failure, Uint8List>(ServerFailure());
    }
  }

  Future<void> _acknowledgeAndPurgeRemoteMedia({required String storagePath}) async {
    try {
      final bool allDownloaded = await remoteDataSource.acknowledgeMediaDownload(
        storagePath: storagePath,
      );
      if (allDownloaded) {
        await remoteDataSource.deleteEncryptedMedia(storagePath: storagePath);
      }
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur _acknowledgeAndPurgeRemoteMedia: $e');
      }
    }
  }

  @override
  Future<Either<Failure, void>> deleteMessageMedia({
    required String roomId,
    required String messageId,
    required String storagePath,
  }) async {
    try {
      await remoteDataSource.deleteEncryptedMedia(storagePath: storagePath);
      await mediaCacheDataSource.deleteMedia(storagePath: storagePath);
      await localDataSource.markMessageMediaAsDeleted(messageId: messageId);
      return const Right<Failure, void>(null);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur deleteMessageMedia: $e\n$stack');
      }
      return const Left<Failure, void>(ServerFailure());
    }
  }

  @override
  Future<void> markLocalMediaAsDeleted({
    required String messageId,
    String? storagePath,
  }) async {
    if (storagePath != null && storagePath.isNotEmpty) {
      await mediaCacheDataSource.deleteMedia(storagePath: storagePath);
    }
    await localDataSource.markMessageMediaAsDeleted(messageId: messageId);
  }

  @override
  Future<Either<Failure, ({PinnedMessageEntity? pinnedMessage, bool isRoomOwner})>> getRoomPinInfo({
    required String roomId,
  }) async {
    try {
      final ({bool isRoomOwner, PinnedMessageEntity? pinnedMessage}) info = await remoteDataSource.getRoomPinInfo(
        roomId: roomId,
      );
      return Right<Failure, ({PinnedMessageEntity? pinnedMessage, bool isRoomOwner})>(info);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur getRoomPinInfo: $e\n$stack');
      }
      return const Left<Failure, ({PinnedMessageEntity? pinnedMessage, bool isRoomOwner})>(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, void>> setRoomPinnedMessage({
    required String roomId,
    PinnedMessageEntity? pinnedMessage,
  }) async {
    try {
      await remoteDataSource.setRoomPinnedMessage(
        roomId: roomId,
        pinnedMessage: pinnedMessage,
      );
      return const Right<Failure, void>(null);
    } on PostgrestException catch (e, stack) {
      if (kDebugMode) {
        print('Erreur Postgrest setRoomPinnedMessage: $e\n$stack');
      }
      return Left<Failure, void>(ForbiddenFailure(message: e.message));
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur setRoomPinnedMessage: $e\n$stack');
      }
      return const Left<Failure, void>(ServerFailure());
    }
  }

  DateTime? _getClearedAt({required String userId, required String roomId}) {
    final String? raw = preferences.getString(_clearedTimestampsKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is Map) {
        final dynamic value = decoded['$userId:$roomId'];
        if (value is String) {
          return DateTime.tryParse(value)?.toUtc();
        }
      }
    } on Exception {
      // Ignorer si la valeur stockée est corrompue
    }
    return null;
  }

  Future<void> _saveClearedAt({
    required String userId,
    required String roomId,
    required DateTime clearedAt,
  }) async {
    final Map<String, String> map = <String, String>{};
    final String? raw = preferences.getString(_clearedTimestampsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final dynamic decoded = jsonDecode(raw);
        if (decoded is Map) {
          decoded.forEach((Object? key, Object? value) {
            if (key is String && value is String) {
              map[key] = value;
            }
          });
        }
      } on Exception {
        // Repartir d'une map propre si le JSON est invalide
      }
    }
    map['$userId:$roomId'] = clearedAt.toUtc().toIso8601String();
    await preferences.setString(_clearedTimestampsKey, jsonEncode(map));
  }

  @override
  Future<Either<Failure, void>> clearRoomHistory({required String roomId}) async {
    try {
      final String userId = _currentUserId;
      if (userId.isNotEmpty) {
        await _saveClearedAt(
          userId: userId,
          roomId: roomId,
          clearedAt: DateTime.now().toUtc(),
        );
      }
      final List<MessageEntity> existingMessages = await localDataSource.getRoomMessages(roomId: roomId);
      final List<String> storagePaths = existingMessages.map((MessageEntity m) => m.attachment?.storagePath).whereType<String>().toList();
      if (storagePaths.isNotEmpty) {
        await mediaCacheDataSource.deleteMultipleMedia(storagePaths: storagePaths);
      }
      await localDataSource.clearRoom(roomId: roomId);
      unawaited(remoteDataSource.markRoomMessagesAsRead(roomId: roomId));
      return const Right<Failure, void>(null);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur clearRoomHistory: $e\n$stack');
      }
      return const Left<Failure, void>(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, void>> editMessage({
    required String roomId,
    required String messageId,
    required String newPlainText,
    required String keyFingerprint,
    EncryptedMediaAttachment? existingAttachment,
    MessageReplyEntity? existingReplyTo,
  }) async {
    try {
      final String userId = _currentUserId;
      if (userId.isEmpty) {
        return const Left<Failure, void>(UnAuthorizedFailure());
      }

      SecretKey? secretKey = await cryptoDataSource.getRoomKey(
        userId: userId,
        roomId: roomId,
        fingerprint: keyFingerprint,
      );
      secretKey ??= await _getOrEnsureRoomKey(userId: userId, roomId: roomId);
      final String effectiveFp = await cryptoDataSource.getSecretKeyFingerprint(secretKey);

      String payloadToEncrypt = newPlainText;
      if (existingAttachment != null || existingReplyTo != null) {
        payloadToEncrypt = jsonEncode(<String, dynamic>{
          'text': newPlainText,
          if (existingAttachment != null) 'attachment': existingAttachment.toJson(),
          if (existingReplyTo != null) 'reply_to': existingReplyTo.toJson(),
        });
      }

      final ({String ciphertext, String fingerprint, String nonce}) encrypted = await cryptoDataSource.encrypt(
        userId: userId,
        plainText: payloadToEncrypt,
        secretKey: secretKey,
      );

      await localDataSource.editLocalMessage(
        messageId: messageId,
        newDecryptedContent: newPlainText,
      );

      unawaited(
        remoteDataSource.updateInTransitMessage(
          messageId: messageId,
          ciphertext: encrypted.ciphertext,
          nonce: encrypted.nonce,
          fingerprint: effectiveFp,
        ),
      );

      await remoteDataSource.publishMessageMutation(
        roomId: roomId,
        messageId: messageId,
        action: 'edit',
        ciphertext: encrypted.ciphertext,
        nonce: encrypted.nonce,
        keyFingerprint: effectiveFp,
      );

      return const Right<Failure, void>(null);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur editMessage: $e\n$stack');
      }
      return const Left<Failure, void>(ChatFailure());
    }
  }

  @override
  Future<Either<Failure, void>> deleteMessage({
    required String roomId,
    required String messageId,
    String? storagePath,
  }) async {
    try {
      await remoteDataSource.deleteInTransitMessage(messageId: messageId);

      final ({bool existed, String? storagePath}) localDeleted = await localDataSource.markLocalMessageAsDeleted(
        messageId: messageId,
      );
      final String? effectiveStoragePath = storagePath ?? localDeleted.storagePath;
      if (effectiveStoragePath != null && effectiveStoragePath.isNotEmpty) {
        await remoteDataSource.deleteEncryptedMedia(storagePath: effectiveStoragePath);
        await mediaCacheDataSource.deleteMedia(storagePath: effectiveStoragePath);
      }

      await remoteDataSource.publishMessageMutation(
        roomId: roomId,
        messageId: messageId,
        action: 'delete',
      );

      return const Right<Failure, void>(null);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur deleteMessage: $e\n$stack');
      }
      return const Left<Failure, void>(ChatFailure());
    }
  }

  @override
  Stream<List<Map<String, dynamic>>> getRoomMessageMutationsStream({required String roomId}) {
    return remoteDataSource.getRoomMessageMutationsStream(roomId: roomId);
  }

  @override
  Future<void> syncRoomMessageMutations({
    required String roomId,
    required List<Map<String, dynamic>> mutationRows,
  }) async {
    if (mutationRows.isEmpty) {
      return;
    }

    final String userId = _currentUserId;
    if (userId.isEmpty) {
      return;
    }

    bool hasPeerMutations = false;

    for (final Map<String, dynamic> row in mutationRows) {
      final String? senderId = row['sender_id'] as String?;
      final String? messageId = row['message_id'] as String?;
      final String? action = row['action'] as String?;
      if (messageId == null || messageId.isEmpty || action == null) {
        continue;
      }

      if (action == 'bot_delete') {
        hasPeerMutations = true;
        final String? reason = row['moderation_reason'] as String?;
        final ({bool existed, String? storagePath}) moderated = await localDataSource.markLocalMessageAsModerated(
          messageId: messageId,
          reason: reason,
        );
        if (moderated.existed && moderated.storagePath != null && moderated.storagePath!.isNotEmpty) {
          await mediaCacheDataSource.deleteMedia(storagePath: moderated.storagePath!);
        }
        continue;
      }

      if (senderId != userId) {
        hasPeerMutations = true;
      } else {
        continue;
      }

      if (action == 'delete') {
        // Ne modifie Drift QUE si le message existe déjà en local (aucune bulle fantôme pour les autres)
        final ({bool existed, String? storagePath}) deleted = await localDataSource.markLocalMessageAsDeleted(
          messageId: messageId,
        );
        if (deleted.existed && deleted.storagePath != null && deleted.storagePath!.isNotEmpty) {
          await mediaCacheDataSource.deleteMedia(storagePath: deleted.storagePath!);
        }
      } else if (action == 'edit') {
        final MessageEntity? existing = await localDataSource.getLocalMessageById(messageId: messageId);
        if (existing == null || existing.isDeleted) {
          continue;
        }

        final String? ciphertext = row['ciphertext'] as String?;
        final String? nonce = row['nonce'] as String?;
        final String? fp = row['key_fingerprint'] as String?;
        if (ciphertext == null || nonce == null) {
          continue;
        }

        final SecretKey? roomKey = await cryptoDataSource.getRoomKey(
          userId: userId,
          roomId: roomId,
          fingerprint: (fp != null && fp.isNotEmpty) ? fp : existing.keyFingerprint,
        );
        if (roomKey == null) {
          continue;
        }

        try {
          final String decryptedPayload = await cryptoDataSource.decrypt(
            ciphertextBase64: ciphertext,
            nonceBase64: nonce,
            secretKey: roomKey,
          );
          String newText = decryptedPayload;
          if (decryptedPayload.startsWith('{') && decryptedPayload.contains('"text"')) {
            try {
              final dynamic decoded = jsonDecode(decryptedPayload);
              if (decoded is Map && decoded.containsKey('text')) {
                newText = (decoded['text'] as String?) ?? '';
              }
            } on Exception {
              // Texte brut
            }
          }
          await localDataSource.editLocalMessage(
            messageId: messageId,
            newDecryptedContent: newText,
          );
        } on Exception catch (e) {
          if (kDebugMode) {
            print('Erreur déchiffrement mutation edit: $e');
          }
        }
      }
    }

    if (hasPeerMutations) {
      unawaited(remoteDataSource.acknowledgeRoomMessageMutations(roomId: roomId));
    }
  }

  @override
  Future<Either<Failure, List<MessageEntity>>> searchMessages({required SearchMessagesParams params}) async {
    try {
      final List<MessageEntity> results = await localDataSource.searchMessages(
        query: params.query,
        roomId: params.roomId,
      );
      return Right<Failure, List<MessageEntity>>(results);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur searchMessages: $e\n$stack');
      }
      return const Left<Failure, List<MessageEntity>>(ChatFailure());
    }
  }

  @override
  Future<Either<Failure, String>> getPassphrase() async {
    try {
      final String userId = _currentUserId;
      final String phrase = await cryptoDataSource.getOrGeneratePassphrase(userId: userId);
      return Right<Failure, String>(phrase);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur getPassphrase: $e\n$stack');
      }
      return const Left<Failure, String>(CryptoFailure());
    }
  }

  @override
  Future<Either<Failure, void>> updatePassphrase({required String newPassphrase}) async {
    try {
      final String userId = _currentUserId;
      await cryptoDataSource.setPassphrase(userId: userId, passphrase: newPassphrase);

      final String publicKey = await cryptoDataSource.getPublicKeyBase64(userId: userId);
      final String fingerprint = await cryptoDataSource.getKeyFingerprint(userId: userId);
      await remoteDataSource.publishPublicKey(publicKey: publicKey, fingerprint: fingerprint);

      return const Right<Failure, void>(null);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur updatePassphrase: $e\n$stack');
      }
      return const Left<Failure, void>(CryptoFailure());
    }
  }

  @override
  Future<Either<Failure, String>> regenerateRandomPassphrase() async {
    try {
      final String userId = _currentUserId;
      final String newPhrase = await cryptoDataSource.regenerateRandomPassphrase(userId: userId);

      final String publicKey = await cryptoDataSource.getPublicKeyBase64(userId: userId);
      final String fingerprint = await cryptoDataSource.getKeyFingerprint(userId: userId);
      await remoteDataSource.publishPublicKey(publicKey: publicKey, fingerprint: fingerprint);

      return Right<Failure, String>(newPhrase);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur regenerateRandomPassphrase: $e\n$stack');
      }
      return const Left<Failure, String>(CryptoFailure());
    }
  }

  @override
  Future<Either<Failure, void>> rotateRoomKeyForNewMember({
    required String roomId,
    required String newMemberId,
  }) async {
    try {
      final String userId = _currentUserId;
      if (userId.isEmpty) {
        return const Right<Failure, void>(null);
      }

      await cryptoDataSource.initLocalKeys(userId: userId);

      // 1. Générer une nouvelle clé de salon pour la nouvelle époque
      final SecretKey newKey = await cryptoDataSource.generateAndStoreRoomKey(
        userId: userId,
        roomId: roomId,
      );
      final String fingerprint = await cryptoDataSource.getSecretKeyFingerprint(newKey);

      // 2. Récupérer les clés publiques de tous les membres actuels + du nouveau membre invité
      final Map<String, String> members = await remoteDataSource.getRoomMembersPublicKeys(roomId: roomId);
      if (!members.containsKey(newMemberId)) {
        final UserPublicKeyModel? newMemberKeyModel = await remoteDataSource.getPeerPublicKey(userId: newMemberId);
        if (newMemberKeyModel != null && newMemberKeyModel.publicKey.isNotEmpty) {
          members[newMemberId] = newMemberKeyModel.publicKey;
        }
      }
      if (!members.containsKey(userId)) {
        final String myKey = await cryptoDataSource.getPublicKeyBase64(userId: userId);
        members[userId] = myKey;
      }

      // 3. Chiffrer la nouvelle clé de salon pour chacun des membres
      final List<Map<String, dynamic>> rowsToUpsert = <Map<String, dynamic>>[];
      for (final MapEntry<String, String> entry in members.entries) {
        final SecretKey pairwiseKey = await cryptoDataSource.deriveSharedKey(
          userId: userId,
          peerPublicKeyBase64: entry.value,
          roomId: roomId,
        );

        final ({String encryptedKey, String nonce}) encrypted = await cryptoDataSource.encryptRoomKey(
          roomKey: newKey,
          pairwiseKey: pairwiseKey,
        );

        rowsToUpsert.add(<String, dynamic>{
          'room_id': roomId,
          'user_id': entry.key,
          'sender_id': userId,
          'encrypted_key': encrypted.encryptedKey,
          'nonce': encrypted.nonce,
          'key_fingerprint': fingerprint,
        });
      }

      if (rowsToUpsert.isNotEmpty) {
        await remoteDataSource.saveRoomKeys(roomKeys: rowsToUpsert);
      }

      return const Right<Failure, void>(null);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur rotateRoomKeyForNewMember: $e\n$stack');
      }
      return const Left<Failure, void>(CryptoFailure());
    }
  }

  @override
  Future<Either<Failure, void>> toggleReaction({required ToggleMessageReactionParams params}) async {
    try {
      final String userId = _currentUserId;
      bool isRemoved = false;
      if (userId.isNotEmpty) {
        final List<Map<String, dynamic>> existing = await localDataSource.getRoomReactions(roomId: params.roomId);
        final bool alreadyReacted = existing.any(
          (Map<String, dynamic> r) => r['message_id'] == params.messageId && r['user_id'] == userId && r['emoji'] == params.emoji,
        );
        isRemoved = alreadyReacted;

        if (alreadyReacted) {
          // Même émoji retapé -> suppression
          await localDataSource.deleteReaction(
            messageId: params.messageId,
            userId: userId,
            emoji: params.emoji,
          );
        } else {
          // Nouvel émoji -> ajout
          await localDataSource.saveReaction(
            roomId: params.roomId,
            messageId: params.messageId,
            userId: userId,
            emoji: params.emoji,
          );
        }
      }

      await remoteDataSource.toggleReaction(
        roomId: params.roomId,
        messageId: params.messageId,
        emoji: params.emoji,
        isRemoved: isRemoved,
      );
      return const Right<Failure, void>(null);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur toggleReaction: $e\n$stack');
      }
      return const Left<Failure, void>(ServerFailure());
    }
  }

  @override
  Stream<List<Map<String, dynamic>>> getRoomReactionsStream({required String roomId}) {
    late final StreamController<List<Map<String, dynamic>>> controller;
    StreamSubscription<List<Map<String, dynamic>>>? localSub;
    StreamSubscription<List<Map<String, dynamic>>>? remoteSub;

    controller = StreamController<List<Map<String, dynamic>>>(
      onListen: () {
        // 1. Émettre les réactions depuis la base locale Drift
        localSub = localDataSource.watchRoomReactions(roomId: roomId).listen(
          (List<Map<String, dynamic>> reactions) {
            if (!controller.isClosed) {
              controller.add(reactions);
            }
          },
        );

        // 2. Synchroniser les réactions distantes éphémères depuis Supabase
        remoteSub = remoteDataSource
            .getRoomReactionsStream(roomId: roomId)
            .listen(
              (List<Map<String, dynamic>> remoteRows) async {
                try {
                  for (final Map<String, dynamic> row in remoteRows) {
                    final bool isRemoved = (row['is_removed'] as bool?) ?? false;
                    final String msgId = row['message_id'] as String;
                    final String uId = row['user_id'] as String;
                    final String emoji = row['emoji'] as String;

                    if (isRemoved) {
                      await localDataSource.deleteReaction(
                        messageId: msgId,
                        userId: uId,
                        emoji: emoji,
                      );
                    } else {
                      await localDataSource.saveReaction(
                        roomId: roomId,
                        messageId: msgId,
                        userId: uId,
                        emoji: emoji,
                        createdAt: row['created_at'] as String?,
                      );
                    }
                  }
                } on Exception catch (e) {
                  if (kDebugMode) {
                    print('Erreur synchronisation réactions distantes: $e');
                  }
                }
              },
              onError: (Object error) {
                if (kDebugMode) {
                  print('Erreur stream réactions distantes: $error');
                }
              },
            );
      },
      onCancel: () async {
        await localSub?.cancel();
        await remoteSub?.cancel();
      },
    );

    return controller.stream;
  }

  Future<void> _syncPeersReadReceipts({required String roomId}) async {
    try {
      final List<({String userId, DateTime lastReadAt})> peersLastRead = await remoteDataSource.getRoomMembersLastRead(roomId: roomId);
      for (final ({String userId, DateTime lastReadAt}) peer in peersLastRead) {
        await localDataSource.markMessagesAsReadByPeer(
          roomId: roomId,
          peerUserId: peer.userId,
          readBefore: peer.lastReadAt,
        );
      }
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur _syncPeersReadReceipts: $e');
      }
    }
  }

  @override
  Future<void> markRoomMessagesAsRead({required String roomId}) async {
    await remoteDataSource.markRoomMessagesAsRead(roomId: roomId);
  }

  @override
  Future<void> markMessagesAsReadByPeer({
    required String roomId,
    required String peerUserId,
    DateTime? readBefore,
  }) async {
    await localDataSource.markMessagesAsReadByPeer(
      roomId: roomId,
      peerUserId: peerUserId,
      readBefore: readBefore,
    );
  }

  @override
  Future<Either<Failure, void>> shareRoomKeyWithSecurityBot({required String roomId}) async {
    try {
      final String userId = _currentUserId;
      if (userId.isEmpty) {
        return const Right<Failure, void>(null);
      }

      final SecretKey activeKey = await _getOrEnsureRoomKey(userId: userId, roomId: roomId);
      await _syncRoomBotKeyBeforeSend(
        userId: userId,
        roomId: roomId,
        currentKey: activeKey,
      );

      return const Right<Failure, void>(null);
    } on Exception catch (e, stack) {
      if (kDebugMode) {
        print('Erreur shareRoomKeyWithSecurityBot: $e\n$stack');
      }
      return const Left<Failure, void>(ServerFailure());
    }
  }
}
