import 'dart:async';

import 'package:dart_either/dart_either.dart';
import 'package:flutter/foundation.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/encrypted_media_attachment.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_reaction_group_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_reply_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/pinned_message_entity.dart';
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
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/params.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/regenerate_passphrase_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/search_messages_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/send_encrypted_message_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/set_room_pinned_message_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/sync_room_message_mutations_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/toggle_message_reaction_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/update_passphrase_use_case.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:signals_flutter/signals_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ChatSignals {
  new({
    required this.initKeysUseCase,
    required this.sendMessageUseCase,
    required this.getMessagesStreamUseCase,
    required this.searchMessagesUseCase,
    required this.getPassphraseUseCase,
    required this.updatePassphraseUseCase,
    required this.regeneratePassphraseUseCase,
    required this.downloadAndDecryptMediaUseCase,
    required this.toggleMessageReactionUseCase,
    required this.getRoomReactionsStreamUseCase,
    required this.markRoomMessagesAsReadUseCase,
    required this.markMessagesAsReadByPeerUseCase,
    required this.deleteMessageMediaUseCase,
    required this.markLocalMediaAsDeletedUseCase,
    required this.getRoomPinInfoUseCase,
    required this.setRoomPinnedMessageUseCase,
    required this.clearRoomHistoryUseCase,
    required this.editMessageUseCase,
    required this.deleteMessageUseCase,
    required this.getRoomMessageMutationsStreamUseCase,
    required this.syncRoomMessageMutationsUseCase,
    required this.supabaseClient,
  });

  final InitializeE2EEKeysUseCase initKeysUseCase;
  final SendEncryptedMessageUseCase sendMessageUseCase;
  final GetChatMessagesStreamUseCase getMessagesStreamUseCase;
  final SearchMessagesUseCase searchMessagesUseCase;
  final GetPassphraseUseCase getPassphraseUseCase;
  final UpdatePassphraseUseCase updatePassphraseUseCase;
  final RegeneratePassphraseUseCase regeneratePassphraseUseCase;
  final DownloadAndDecryptMediaUseCase downloadAndDecryptMediaUseCase;
  final ToggleMessageReactionUseCase toggleMessageReactionUseCase;
  final GetRoomReactionsStreamUseCase getRoomReactionsStreamUseCase;
  final MarkRoomMessagesAsReadUseCase markRoomMessagesAsReadUseCase;
  final MarkMessagesAsReadByPeerUseCase markMessagesAsReadByPeerUseCase;
  final DeleteMessageMediaUseCase deleteMessageMediaUseCase;
  final MarkLocalMediaAsDeletedUseCase markLocalMediaAsDeletedUseCase;
  final GetRoomPinInfoUseCase getRoomPinInfoUseCase;
  final SetRoomPinnedMessageUseCase setRoomPinnedMessageUseCase;
  final ClearRoomHistoryUseCase clearRoomHistoryUseCase;
  final EditMessageUseCase editMessageUseCase;
  final DeleteMessageUseCase deleteMessageUseCase;
  final GetRoomMessageMutationsStreamUseCase getRoomMessageMutationsStreamUseCase;
  final SyncRoomMessageMutationsUseCase syncRoomMessageMutationsUseCase;
  final SupabaseClient supabaseClient;

  static const Duration _typingMaxDuration = Duration(minutes: 1);

  final Signal<bool> isLoading = .new(false);
  final Signal<bool> isSending = .new(false);
  final Signal<bool> isSearching = .new(false);
  final Signal<bool> isPassphraseLoading = .new(false);
  final Signal<bool> isTyping = .new(false);
  final Signal<bool> isCurrentUserRoomOwner = .new(false);
  final Signal<String?> currentRoomId = .new(null);
  final Signal<String?> selectedMessageId = signal<String?>(null);
  final Signal<MessageViewModel?> replyingToMessage = signal<MessageViewModel?>(null);
  final Signal<PinnedMessageEntity?> pinnedMessage = signal<PinnedMessageEntity?>(null);
  final Signal<Set<String>> revealedBlockedMessageIds = signal<Set<String>>(<String>{});
  final Signal<String?> currentPassphrase = signal<String?>(null);
  final Signal<List<MessageViewModel>> messages = signal<List<MessageViewModel>>(<MessageViewModel>[]);
  final Signal<List<MessageViewModel>> searchResults = signal<List<MessageViewModel>>(<MessageViewModel>[]);
  final Signal<List<String>> typingUsernames = signal<List<String>>(<String>[]);
  final Signal<Map<String, int>> unreadCountsByRoomId = signal<Map<String, int>>(<String, int>{});

  final Map<String, Uint8List> _decryptedMediaCache = <String, Uint8List>{};
  final Set<String> _locallyReadMessageIds = <String>{};
  final Set<String> _baselineSeenMessageIds = <String>{};
  bool _hasCapturedBaselineWithoutReadBy = false;

  List<MessageEntity> _rawEntities = <MessageEntity>[];
  List<Map<String, dynamic>> _rawReactionRows = <Map<String, dynamic>>[];

  StreamSubscription<Either<Failure, List<MessageEntity>>>? _messagesSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _reactionsSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _mutationsSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _unreadMessagesSubscription;
  String? _unreadListenerUserId;
  RealtimeChannel? _typingChannel;
  Timer? _typingResetTimer;
  Timer? _typingExpiryCleanupTimer;
  String? _cachedCurrentUsername;
  String? _cachedCurrentUserId;

  int getUnreadCountForRoom(String roomId) => unreadCountsByRoomId.value[roomId] ?? 0;

  MessageViewModel? get selectedMessage {
    final String? id = selectedMessageId.value;
    if (id == null) {
      return null;
    }
    for (final MessageViewModel item in messages.value) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  void toggleSelectedMessage(String messageId) {
    selectedMessageId.value = selectedMessageId.value == messageId ? null : messageId;
  }

  void clearSelectedMessage() {
    if (selectedMessageId.value != null) {
      selectedMessageId.value = null;
    }
  }

  void setReplyTo(MessageViewModel message) {
    replyingToMessage.value = message;
    clearSelectedMessage();
  }

  void cancelReply() {
    replyingToMessage.value = null;
  }

  void revealBlockedMessage(String messageId) {
    revealedBlockedMessageIds.value = <String>{...revealedBlockedMessageIds.value, messageId};
  }

  void hideBlockedMessage(String messageId) {
    final Set<String> updated = Set<String>.from(revealedBlockedMessageIds.value)..remove(messageId);
    revealedBlockedMessageIds.value = updated;
  }

  Future<void> toggleReaction({
    required String messageId,
    required String emoji,
  }) async {
    final String? roomId = currentRoomId.value;
    if (roomId == null) {
      return;
    }
    clearSelectedMessage();
    await toggleMessageReactionUseCase(
      ToggleMessageReactionParams(
        roomId: roomId,
        messageId: messageId,
        emoji: emoji,
      ),
    );
  }

  void startListeningToUnreadMessages() {
    final String currentUserId = supabaseClient.auth.currentUser?.id ?? '';
    if (currentUserId.isEmpty) {
      return;
    }
    if (_unreadMessagesSubscription != null && _unreadListenerUserId == currentUserId) {
      return;
    }

    unawaited(_unreadMessagesSubscription?.cancel());
    _unreadListenerUserId = currentUserId;
    _hasCapturedBaselineWithoutReadBy = false;
    _baselineSeenMessageIds.clear();

    _unreadMessagesSubscription = supabaseClient
        .from('messages')
        .stream(primaryKey: <String>['id'])
        .listen(
          (List<Map<String, dynamic>> rows) {
            final String activeUserId = supabaseClient.auth.currentUser?.id ?? '';
            if (activeUserId.isEmpty) {
              return;
            }

            final String? openRoomId = currentRoomId.value;
            final Map<String, int> counts = <String, int>{};

            final bool schemaHasReadBy = rows.isEmpty || rows.first.containsKey('read_by');
            if (!schemaHasReadBy && !_hasCapturedBaselineWithoutReadBy) {
              for (final Map<String, dynamic> row in rows) {
                final String? id = row['id'] as String?;
                if (id != null) {
                  _baselineSeenMessageIds.add(id);
                }
              }
              _hasCapturedBaselineWithoutReadBy = true;
            }

            for (final Map<String, dynamic> row in rows) {
              final String? id = row['id'] as String?;
              final String? roomId = row['room_id'] as String?;
              final String? senderId = row['sender_id'] as String?;
              if (id == null || roomId == null || senderId == null || senderId == activeUserId) {
                continue;
              }

              if (openRoomId == roomId) {
                _locallyReadMessageIds.add(id);
                continue;
              }

              if (_locallyReadMessageIds.contains(id)) {
                continue;
              }

              if (row.containsKey('read_by')) {
                final List<Object?> rawReadBy = row['read_by'] as List<Object?>? ?? <Object?>[];
                final bool isReadInDb = rawReadBy.any((Object? item) => item?.toString() == activeUserId);
                if (isReadInDb) {
                  continue;
                }
              } else if (_baselineSeenMessageIds.contains(id)) {
                continue;
              }

              counts[roomId] = (counts[roomId] ?? 0) + 1;
            }

            unreadCountsByRoomId.value = counts;
          },
          onError: (Object error) {
            if (kDebugMode) {
              print('Erreur stream messages non lus: $error');
            }
          },
        );
  }

  void _markRoomAsReadLocally(String roomId, [Iterable<String>? messageIds]) {
    if (messageIds != null) {
      _locallyReadMessageIds.addAll(messageIds);
    }
    unawaited(
      Future<void>.microtask(() {
        if (unreadCountsByRoomId.value.containsKey(roomId)) {
          final Map<String, int> updated = Map<String, int>.from(unreadCountsByRoomId.value)..remove(roomId);
          unreadCountsByRoomId.value = updated;
        }
      }),
    );
  }

  String? get typingIndicatorText {
    final List<String> names = typingUsernames.value;
    if (names.isEmpty) {
      return null;
    }
    if (names.length == 1) {
      return '${names.first} est en train d’écrire...';
    }
    if (names.length == 2) {
      return '${names[0]} et ${names[1]} sont en train d’écrire...';
    }
    final String others = names.sublist(0, names.length - 1).join(', ');
    return '$others et ${names.last} sont en train d’écrire...';
  }

  Future<void> initializeKeys() async {
    final Either<Failure, void> result = await initKeysUseCase();
    result.fold(
      ifLeft: (Failure failure) {
        if (kDebugMode) {
          print('Erreur initialisation clés E2EE: ${failure.message}');
        }
      },
      ifRight: (_) {
        if (kDebugMode) {
          print('Clés E2EE initialisées et synchronisées avec succès');
        }
      },
    );
  }

  Future<void> loadPassphrase() async {
    isPassphraseLoading.value = true;
    final Either<Failure, String> result = await getPassphraseUseCase();
    result.fold(
      ifLeft: (Failure failure) {
        isPassphraseLoading.value = false;
        if (kDebugMode) {
          print('Erreur chargement phrase secrète: ${failure.message}');
        }
      },
      ifRight: (String phrase) {
        currentPassphrase.value = phrase;
        isPassphraseLoading.value = false;
      },
    );
  }

  Future<bool> changePassphrase(String newPassphrase) async {
    isPassphraseLoading.value = true;
    final Either<Failure, void> result = await updatePassphraseUseCase(newPassphrase);
    final bool isSuccess = result.fold(
      ifLeft: (Failure failure) {
        isPassphraseLoading.value = false;
        if (kDebugMode) {
          print('Erreur mise à jour phrase secrète: ${failure.message}');
        }
        return false;
      },
      ifRight: (_) {
        currentPassphrase.value = newPassphrase.trim();
        isPassphraseLoading.value = false;
        return true;
      },
    );
    return isSuccess;
  }

  Future<String?> generateNewRandomPassphrase() async {
    isPassphraseLoading.value = true;
    final Either<Failure, String> result = await regeneratePassphraseUseCase();
    final String? phrase = result.fold(
      ifLeft: (Failure failure) {
        isPassphraseLoading.value = false;
        if (kDebugMode) {
          print('Erreur génération nouvelle phrase: ${failure.message}');
        }
        return null;
      },
      ifRight: (String newPhrase) {
        currentPassphrase.value = newPhrase;
        isPassphraseLoading.value = false;
        return newPhrase;
      },
    );
    return phrase;
  }

  void subscribeToRoom({required String roomId, String? peerPublicKeyBase64}) {
    unawaited(_messagesSubscription?.cancel());
    unawaited(_reactionsSubscription?.cancel());
    unawaited(_mutationsSubscription?.cancel());
    _rawEntities = <MessageEntity>[];
    _rawReactionRows = <Map<String, dynamic>>[];
    currentRoomId.value = roomId;
    pinnedMessage.value = null;
    isCurrentUserRoomOwner.value = false;
    isLoading.value = true;
    _markRoomAsReadLocally(roomId);
    unawaited(markRoomMessagesAsReadUseCase(roomId: roomId));
    unawaited(_loadRoomPinInfo(roomId: roomId));

    final String currentUserId = supabaseClient.auth.currentUser?.id ?? '';
    unawaited(_subscribeToTypingChannel(roomId: roomId));

    _reactionsSubscription = getRoomReactionsStreamUseCase(roomId: roomId).listen((List<Map<String, dynamic>> rows) {
      _rawReactionRows = rows;
      _rebuildMessagesWithReactions(currentUserId: currentUserId);
    });

    _mutationsSubscription = getRoomMessageMutationsStreamUseCase(roomId: roomId).listen((List<Map<String, dynamic>> rows) {
      unawaited(syncRoomMessageMutationsUseCase(roomId: roomId, mutationRows: rows));
    });

    _messagesSubscription =
        getMessagesStreamUseCase(
          GetChatMessagesStreamParams(roomId: roomId, peerPublicKeyBase64: peerPublicKeyBase64),
        ).listen((Either<Failure, List<MessageEntity>> either) {
          either.fold(
            ifLeft: (Failure failure) {
              isLoading.value = false;
              if (kDebugMode) {
                print('Erreur stream messages: ${failure.message}');
              }
            },
            ifRight: (List<MessageEntity> entities) {
              _rawEntities = entities;
              _markRoomAsReadLocally(roomId, entities.map((MessageEntity e) => e.id));

              final bool hasUnreadFromPeers = entities.any(
                (MessageEntity e) => e.senderId != currentUserId && !e.readBy.contains(currentUserId),
              );
              if (hasUnreadFromPeers) {
                unawaited(markRoomMessagesAsReadUseCase(roomId: roomId));
                if (_typingChannel != null) {
                  unawaited(
                    _typingChannel!.sendBroadcastMessage(
                      event: 'read_receipt',
                      payload: <String, dynamic>{'user_id': currentUserId, 'room_id': roomId},
                    ),
                  );
                }
              }

              _rebuildMessagesWithReactions(currentUserId: currentUserId);
              isLoading.value = false;
            },
          );
        });
  }

  void _rebuildMessagesWithReactions({required String currentUserId}) {
    // Regroupe les réactions par message_id puis par emoji (Set pour garantir l'unicité par utilisateur)
    final Map<String, Map<String, Set<String>>> reactionsByMessage = <String, Map<String, Set<String>>>{};
    for (final Map<String, dynamic> row in _rawReactionRows) {
      final String? msgId = row['message_id'] as String?;
      final String? emoji = row['emoji'] as String?;
      final String? uId = row['user_id'] as String?;
      if (msgId == null || emoji == null || uId == null) {
        continue;
      }
      reactionsByMessage.putIfAbsent(msgId, () => <String, Set<String>>{});
      reactionsByMessage[msgId]!.putIfAbsent(emoji, () => <String>{});
      reactionsByMessage[msgId]![emoji]!.add(uId);
    }

    messages.value = _rawEntities.map((MessageEntity e) {
      final Map<String, Set<String>>? msgReactions = reactionsByMessage[e.id];
      final List<MessageReactionGroupEntity> groups = <MessageReactionGroupEntity>[];

      if (msgReactions != null) {
        msgReactions.forEach((String emoji, Set<String> userIds) {
          groups.add(
            MessageReactionGroupEntity(
              emoji: emoji,
              count: userIds.length,
              userIds: userIds.toList(),
              hasReacted: userIds.contains(currentUserId),
            ),
          );
        });
      }

      final String? resolvedSenderUsername = (e.senderUsername != null && e.senderUsername!.isNotEmpty)
          ? e.senderUsername
          : (e.senderId == currentUserId ? _cachedCurrentUsername : null);

      final MessageEntity enrichedEntity = MessageEntity(
        id: e.id,
        roomId: e.roomId,
        senderId: e.senderId,
        decryptedContent: e.decryptedContent,
        keyFingerprint: e.keyFingerprint,
        createdAt: e.createdAt,
        senderUsername: resolvedSenderUsername,
        senderAvatarUrl: e.senderAvatarUrl,
        mediaUrl: e.mediaUrl,
        attachment: e.attachment,
        readBy: e.readBy,
        reactions: groups,
        replyTo: e.replyTo,
        isEdited: e.isEdited,
        isDeleted: e.isDeleted,
      );

      return MessageViewModel(enrichedEntity, currentUserId: currentUserId);
    }).toList();
  }

  Future<void> _subscribeToTypingChannel({required String roomId}) async {
    await _leaveTypingChannel();
    unawaited(_resolveCurrentUsername());

    final RealtimeChannel channel = supabaseClient.channel('room_typing:$roomId');
    _typingChannel = channel;

    channel
        .onPresenceSync((_) {
          _syncTypingUsers();
        })
        .onBroadcast(
          event: 'read_receipt',
          callback: (Map<String, dynamic> payload) {
            final String? readerUserId = payload['user_id'] as String?;
            final String currentUserId = supabaseClient.auth.currentUser?.id ?? '';
            if (readerUserId != null && readerUserId.isNotEmpty && readerUserId != currentUserId) {
              unawaited(markMessagesAsReadByPeerUseCase(roomId: roomId, peerUserId: readerUserId));
            }
          },
        )
        .onBroadcast(
          event: 'media_deleted',
          callback: (Map<String, dynamic> payload) {
            final String? messageId = payload['message_id'] as String?;
            final String? storagePath = payload['storage_path'] as String?;
            if (messageId != null && messageId.isNotEmpty) {
              if (storagePath != null && storagePath.isNotEmpty) {
                _decryptedMediaCache.remove(storagePath);
              }
              unawaited(
                markLocalMediaAsDeletedUseCase(
                  messageId: messageId,
                  storagePath: storagePath,
                ),
              );
            }
          },
        )
        .onBroadcast(
          event: 'pinned_message_updated',
          callback: (Map<String, dynamic> payload) {
            final dynamic rawPinned = payload['pinned_message'];
            if (rawPinned == null) {
              pinnedMessage.value = null;
            } else if (rawPinned is Map) {
              pinnedMessage.value = PinnedMessageEntity.fromJson(
                Map<String, dynamic>.from(rawPinned),
              );
            }
          },
        )
        .subscribe((RealtimeSubscribeStatus status, Object? error) {
          if (status == RealtimeSubscribeStatus.subscribed) {
            final String currentUserId = supabaseClient.auth.currentUser?.id ?? '';
            if (currentUserId.isNotEmpty) {
              unawaited(
                channel.sendBroadcastMessage(
                  event: 'read_receipt',
                  payload: <String, dynamic>{'user_id': currentUserId, 'room_id': roomId},
                ),
              );
            }
          }
        });
  }

  void _syncTypingUsers() {
    _typingExpiryCleanupTimer?.cancel();
    _typingExpiryCleanupTimer = null;

    final RealtimeChannel? channel = _typingChannel;
    if (channel == null) {
      typingUsernames.value = <String>[];
      return;
    }

    final String currentUserId = supabaseClient.auth.currentUser?.id ?? '';
    final DateTime now = DateTime.now().toUtc();
    final List<SinglePresenceState> states = channel.presenceState();

    final Map<String, String> activeByUserId = <String, String>{};
    Duration? shortestRemaining;

    for (final SinglePresenceState state in states) {
      for (final Presence presence in state.presences) {
        final Map<String, dynamic> payload = presence.payload;
        final String? userId = payload['user_id'] as String?;
        final bool typing = payload['is_typing'] == true;
        if (userId == null || userId.isEmpty || userId == currentUserId || !typing) {
          continue;
        }

        final String? typedAtRaw = payload['typed_at'] as String?;
        final DateTime? typedAt = typedAtRaw != null ? DateTime.tryParse(typedAtRaw)?.toUtc() : null;
        if (typedAt != null) {
          final Duration elapsed = now.difference(typedAt);
          if (elapsed >= _typingMaxDuration) {
            continue;
          }
          final Duration remaining = _typingMaxDuration - elapsed;
          if (shortestRemaining == null || remaining < shortestRemaining) {
            shortestRemaining = remaining;
          }
        }

        final String rawName = (payload['username'] as String? ?? '').trim();
        activeByUserId[userId] = rawName.isNotEmpty ? rawName : 'Utilisateur';
      }
    }

    typingUsernames.value = activeByUserId.values.toList();

    if (shortestRemaining != null) {
      _typingExpiryCleanupTimer = Timer(shortestRemaining + const Duration(milliseconds: 250), _syncTypingUsers);
    }
  }

  Future<String> _resolveCurrentUsername() async {
    final User? user = supabaseClient.auth.currentUser;
    if (user == null) {
      return 'Utilisateur';
    }
    if (_cachedCurrentUserId == user.id && _cachedCurrentUsername != null) {
      return _cachedCurrentUsername!;
    }
    try {
      final PostgrestMap? row = await supabaseClient.from('profiles').select('username, user_tag').eq('id', user.id).maybeSingle();
      final String? dbUsername = (row?['username'] as String?)?.trim();
      final String? dbTag = (row?['user_tag'] as String?)?.trim();
      final String? metaUsername = (user.userMetadata?['username'] as String?)?.trim();
      final String? metaTag = (user.userMetadata?['user_tag'] as String?)?.trim();

      final String resolved = (dbUsername != null && dbUsername.isNotEmpty)
          ? dbUsername
          : (metaUsername != null && metaUsername.isNotEmpty)
          ? metaUsername
          : (dbTag != null && dbTag.isNotEmpty)
          ? dbTag
          : (metaTag != null && metaTag.isNotEmpty)
          ? metaTag
          : 'Utilisateur';

      _cachedCurrentUserId = user.id;
      _cachedCurrentUsername = resolved;
      return resolved;
    } on Exception catch (_) {
      final String fallback = (user.userMetadata?['username'] as String?)?.trim() ?? 'Utilisateur';
      return fallback.isNotEmpty ? fallback : 'Utilisateur';
    }
  }

  void onInputTextChanged(String text) {
    if (text.trim().isEmpty) {
      if (isTyping.value) {
        unawaited(setTyping(value: false));
      }
      return;
    }

    if (!isTyping.value) {
      unawaited(setTyping(value: true));
    }
  }

  Future<void> setTyping({required bool value}) async {
    _typingResetTimer?.cancel();
    _typingResetTimer = null;

    if (!value) {
      if (!isTyping.value) {
        return;
      }
      isTyping.value = false;
      try {
        await _typingChannel?.untrack();
      } on Exception catch (_) {}
      return;
    }

    isTyping.value = true;
    _typingResetTimer = Timer(_typingMaxDuration, () {
      unawaited(setTyping(value: false));
    });

    final String userId = supabaseClient.auth.currentUser?.id ?? '';
    if (userId.isEmpty || _typingChannel == null) {
      return;
    }

    final String username = await _resolveCurrentUsername();
    if (!isTyping.value || _typingChannel == null) {
      return;
    }

    try {
      await _typingChannel!.track(<String, dynamic>{
        'user_id': userId,
        'username': username,
        'is_typing': true,
        'typed_at': DateTime.now().toUtc().toIso8601String(),
      });
    } on Exception catch (_) {}
  }

  Future<void> _leaveTypingChannel() async {
    _typingResetTimer?.cancel();
    _typingResetTimer = null;
    _typingExpiryCleanupTimer?.cancel();
    _typingExpiryCleanupTimer = null;

    final RealtimeChannel? channel = _typingChannel;
    _typingChannel = null;

    await Future<void>.delayed(Duration.zero);
    isTyping.value = false;
    typingUsernames.value = <String>[];

    if (channel != null) {
      try {
        await channel.untrack();
        await channel.unsubscribe();
        await supabaseClient.removeChannel(channel);
      } on Exception catch (_) {}
    }
  }

  Future<bool> sendMessage({
    required String roomId,
    String plainText = '',
    String? peerPublicKeyBase64,
    String? mediaUrl,
    Uint8List? mediaBytes,
    String? mediaFileName,
    String? mediaMimeType,
    MessageReplyEntity? replyTo,
  }) async {
    final String trimmedText = plainText.trim();
    if (trimmedText.isEmpty && mediaBytes == null && mediaUrl == null) {
      return false;
    }

    final MessageReplyEntity? effectiveReplyTo = replyTo ?? replyingToMessage.value?.toReplyEntity();
    cancelReply();

    unawaited(setTyping(value: false));
    isSending.value = true;
    final Either<Failure, MessageEntity> result = await sendMessageUseCase(
      SendEncryptedMessageParams(
        roomId: roomId,
        plainText: trimmedText,
        peerPublicKeyBase64: peerPublicKeyBase64,
        mediaUrl: mediaUrl,
        mediaBytes: mediaBytes,
        mediaFileName: mediaFileName,
        mediaMimeType: mediaMimeType,
        replyTo: effectiveReplyTo,
      ),
    );

    final bool isSuccess = result.fold(
      ifLeft: (Failure failure) {
        isSending.value = false;
        if (kDebugMode) {
          print('Erreur envoi message: ${failure.message}');
        }
        return false;
      },
      ifRight: (MessageEntity entity) {
        isSending.value = false;
        return true;
      },
    );
    return isSuccess;
  }

  Future<Uint8List?> getOrDownloadMedia(EncryptedMediaAttachment attachment, {String? messageId}) async {
    if (attachment.isDeleted) {
      return null;
    }
    if (_decryptedMediaCache.containsKey(attachment.storagePath)) {
      return _decryptedMediaCache[attachment.storagePath];
    }

    final Either<Failure, Uint8List> result = await downloadAndDecryptMediaUseCase(attachment);
    final Uint8List? decrypted = result.fold(
      ifLeft: (Failure failure) {
        if (failure is NotFoundFailure && messageId != null && messageId.isNotEmpty) {
          unawaited(
            markLocalMediaAsDeletedUseCase(
              messageId: messageId,
              storagePath: attachment.storagePath,
            ),
          );
        }
        if (kDebugMode) {
          print('Erreur téléchargement/déchiffrement média: ${failure.message}');
        }
        return null;
      },
      ifRight: (Uint8List bytes) {
        _decryptedMediaCache[attachment.storagePath] = bytes;
        return bytes;
      },
    );
    return decrypted;
  }

  Future<bool> deleteMessageMedia(MessageViewModel message) async {
    final EncryptedMediaAttachment? attachment = message.attachment;
    if (attachment == null || !message.isMe) {
      return false;
    }

    _decryptedMediaCache.remove(attachment.storagePath);

    unawaited(
      _typingChannel?.sendBroadcastMessage(
        event: 'media_deleted',
        payload: <String, dynamic>{
          'message_id': message.id,
          'storage_path': attachment.storagePath,
          'room_id': message.roomId,
        },
      ),
    );

    final Either<Failure, void> result = await deleteMessageMediaUseCase(
      roomId: message.roomId,
      messageId: message.id,
      storagePath: attachment.storagePath,
    );

    return result.isRight;
  }

  Future<void> _loadRoomPinInfo({required String roomId}) async {
    final Either<Failure, ({PinnedMessageEntity? pinnedMessage, bool isRoomOwner})> result = await getRoomPinInfoUseCase(
      roomId: roomId,
    );
    if (currentRoomId.value != roomId) {
      return;
    }
    result.fold(
      ifLeft: (Failure failure) {
        if (kDebugMode) {
          print('Erreur _loadRoomPinInfo: ${failure.message}');
        }
      },
      ifRight: (({bool isRoomOwner, PinnedMessageEntity? pinnedMessage}) info) {
        pinnedMessage.value = info.pinnedMessage;
        isCurrentUserRoomOwner.value = info.isRoomOwner;
      },
    );
  }

  Future<bool> pinMessage(MessageViewModel message) async {
    if (!isCurrentUserRoomOwner.value) {
      return false;
    }

    final PinnedMessageEntity entity = message.toPinnedMessageEntity();
    final Either<Failure, void> result = await setRoomPinnedMessageUseCase(
      roomId: message.roomId,
      pinnedMessage: entity,
    );

    if (result.isRight) {
      pinnedMessage.value = entity;
      clearSelectedMessage();
      unawaited(
        _typingChannel?.sendBroadcastMessage(
          event: 'pinned_message_updated',
          payload: <String, dynamic>{
            'room_id': message.roomId,
            'pinned_message': entity.toJson(),
          },
        ),
      );
      return true;
    }
    return false;
  }

  Future<bool> unpinMessage() async {
    final String? roomId = currentRoomId.value;
    if (!isCurrentUserRoomOwner.value || roomId == null) {
      return false;
    }

    final Either<Failure, void> result = await setRoomPinnedMessageUseCase(
      roomId: roomId,
    );

    if (result.isRight) {
      pinnedMessage.value = null;
      clearSelectedMessage();
      unawaited(
        _typingChannel?.sendBroadcastMessage(
          event: 'pinned_message_updated',
          payload: <String, dynamic>{
            'room_id': roomId,
            'pinned_message': null,
          },
        ),
      );
      return true;
    }
    return false;
  }

  Future<bool> clearCurrentRoomHistory({required String roomId}) async {
    final Either<Failure, void> result = await clearRoomHistoryUseCase(roomId: roomId);
    if (result.isRight) {
      _rawEntities = <MessageEntity>[];
      _rawReactionRows = <Map<String, dynamic>>[];
      _decryptedMediaCache.clear();
      messages.value = <MessageViewModel>[];
      selectedMessageId.value = null;
      replyingToMessage.value = null;
      revealedBlockedMessageIds.value = <String>{};
      clearSearch();
      _markRoomAsReadLocally(roomId);
      return true;
    }
    return false;
  }

  Future<bool> editMessage({
    required MessageViewModel message,
    required String newPlainText,
  }) async {
    final String trimmed = newPlainText.trim();
    if (!message.isMe || message.isDeleted || trimmed.isEmpty || trimmed == message.content) {
      return false;
    }

    final Either<Failure, void> result = await editMessageUseCase(
      roomId: message.roomId,
      messageId: message.id,
      newPlainText: trimmed,
      keyFingerprint: message.keyFingerprint,
      existingAttachment: message.attachment,
      existingReplyTo: message.replyTo,
    );

    if (result.isRight) {
      clearSelectedMessage();
      return true;
    }
    return false;
  }

  Future<bool> deleteMessage(MessageViewModel message) async {
    if (!message.isMe || message.isDeleted) {
      return false;
    }

    final String? storagePath = message.attachment?.storagePath;
    if (storagePath != null && storagePath.isNotEmpty) {
      _decryptedMediaCache.remove(storagePath);
    }

    final Either<Failure, void> result = await deleteMessageUseCase(
      roomId: message.roomId,
      messageId: message.id,
      storagePath: storagePath,
    );

    if (result.isRight) {
      clearSelectedMessage();
      return true;
    }
    return false;
  }

  Future<void> search({required String query, String? roomId}) async {
    final String trimmed = query.trim();
    if (trimmed.isEmpty) {
      searchResults.value = <MessageViewModel>[];
      isSearching.value = false;
      return;
    }

    isSearching.value = true;
    final String currentUserId = supabaseClient.auth.currentUser?.id ?? '';

    final Either<Failure, List<MessageEntity>> result = await searchMessagesUseCase(
      SearchMessagesParams(query: trimmed, roomId: roomId),
    );

    result.fold(
      ifLeft: (Failure failure) {
        isSearching.value = false;
        searchResults.value = <MessageViewModel>[];
      },
      ifRight: (List<MessageEntity> entities) {
        isSearching.value = false;
        searchResults.value = entities.map((MessageEntity e) => MessageViewModel(e, currentUserId: currentUserId)).toList();
      },
    );
  }

  void clearSearch() {
    searchResults.value = <MessageViewModel>[];
    isSearching.value = false;
  }

  int clearMediaCache() {
    final int count = _decryptedMediaCache.length;
    _decryptedMediaCache.clear();
    return count;
  }

  Future<void> dispose() async {
    await _leaveTypingChannel();
    await _messagesSubscription?.cancel();
    _messagesSubscription = null;
    await _reactionsSubscription?.cancel();
    _reactionsSubscription = null;
    await _mutationsSubscription?.cancel();
    _mutationsSubscription = null;
    currentRoomId.value = null;
    selectedMessageId.value = null;
    replyingToMessage.value = null;
    pinnedMessage.value = null;
    isCurrentUserRoomOwner.value = false;
    revealedBlockedMessageIds.value = <String>{};
    messages.value = <MessageViewModel>[];
    _decryptedMediaCache.clear();
    clearSearch();
  }
}
