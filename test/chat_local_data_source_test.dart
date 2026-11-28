import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rose_gold_app_messenger/features/chat/data/datasources/chat_local_data_source.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_entity.dart';
import 'package:rose_gold_app_messenger/features/core/database/app_database.dart';

void main() {
  late AppDatabase db;
  late ChatLocalDataSource dataSource;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dataSource = ChatLocalDataSourceImpl(database: db);
  });

  tearDown(() async {
    await db.close();
  });

  test('Save, retrieve and search decrypted messages in Drift', () async {
    const MessageEntity message1 = MessageEntity(
      id: 'm1',
      roomId: 'room_1',
      senderId: 'user_alice',
      decryptedContent: 'Rendez-vous secret à 18h',
      keyFingerprint: 'fp1',
      createdAt: '2026-10-27T18:00:00.000Z',
    );

    const MessageEntity message2 = MessageEntity(
      id: 'm2',
      roomId: 'room_1',
      senderId: 'user_bob',
      decryptedContent: 'Parfait, le fichier est envoyé',
      keyFingerprint: 'fp2',
      createdAt: '2026-10-27T18:05:00.000Z',
    );

    await dataSource.saveMessages(<MessageEntity>[message1, message2]);

    final List<MessageEntity> roomMessages = await dataSource.getRoomMessages(roomId: 'room_1');
    expect(roomMessages.length, equals(2));
    expect(roomMessages.first.decryptedContent, equals('Rendez-vous secret à 18h'));

    final List<MessageEntity> searchSecret = await dataSource.searchMessages(query: 'secret');
    expect(searchSecret.length, equals(1));
    expect(searchSecret.first.id, equals('m1'));

    final List<MessageEntity> searchFichier = await dataSource.searchMessages(query: 'fichier', roomId: 'room_1');
    expect(searchFichier.length, equals(1));
    expect(searchFichier.first.id, equals('m2'));

    final List<MessageEntity> searchNotFound = await dataSource.searchMessages(query: 'introuvable');
    expect(searchNotFound.isEmpty, isTrue);
  });

  test('clearRoom deletes local messages and reactions only for the targeted room', () async {
    const MessageEntity room1Msg = MessageEntity(
      id: 'm1',
      roomId: 'room_1',
      senderId: 'alice',
      decryptedContent: 'Message salon 1',
      keyFingerprint: 'fp1',
      createdAt: '2026-11-26T10:00:00.000Z',
    );
    const MessageEntity room2Msg = MessageEntity(
      id: 'm2',
      roomId: 'room_2',
      senderId: 'bob',
      decryptedContent: 'Message salon 2',
      keyFingerprint: 'fp2',
      createdAt: '2026-11-26T10:05:00.000Z',
    );

    await dataSource.saveMessages(<MessageEntity>[room1Msg, room2Msg]);
    await dataSource.saveReaction(roomId: 'room_1', messageId: 'm1', userId: 'alice', emoji: '🔥');
    await dataSource.saveReaction(roomId: 'room_2', messageId: 'm2', userId: 'bob', emoji: '❤️');

    await dataSource.clearRoom(roomId: 'room_1');

    final List<MessageEntity> remainingRoom1 = await dataSource.getRoomMessages(roomId: 'room_1');
    final List<MessageEntity> remainingRoom2 = await dataSource.getRoomMessages(roomId: 'room_2');
    expect(remainingRoom1, isEmpty);
    expect(remainingRoom2.length, equals(1));
    expect(remainingRoom2.first.id, equals('m2'));
  });

  test('editLocalMessage and markLocalMessageAsDeleted only mutate existing local messages', () async {
    const MessageEntity msg = MessageEntity(
      id: 'm_edit_1',
      roomId: 'room_1',
      senderId: 'alice',
      decryptedContent: 'Texte initial',
      keyFingerprint: 'fp1',
      createdAt: '2026-11-27T09:00:00.000Z',
    );
    await dataSource.saveMessage(msg);

    // 1. Édition d'un message absent en local -> ignorée (aucune bulle fantôme)
    final bool unknownEdit = await dataSource.editLocalMessage(
      messageId: 'unknown_id',
      newDecryptedContent: 'Ne doit pas apparaître',
    );
    expect(unknownEdit, isFalse);
    expect(await dataSource.getLocalMessageById(messageId: 'unknown_id'), isNull);

    // 2. Édition d'un message présent en local -> contenu mis à jour + isEdited = true
    final bool okEdit = await dataSource.editLocalMessage(
      messageId: 'm_edit_1',
      newDecryptedContent: 'Texte modifié',
    );
    expect(okEdit, isTrue);
    final MessageEntity? edited = await dataSource.getLocalMessageById(messageId: 'm_edit_1');
    expect(edited?.decryptedContent, equals('Texte modifié'));
    expect(edited?.isEdited, isTrue);
    expect(edited?.isDeleted, isFalse);

    // 3. Suppression d'un message absent en local -> ignorée (aucune bulle supprimée fantôme)
    final ({bool existed, String? storagePath}) unknownDelete = await dataSource.markLocalMessageAsDeleted(
      messageId: 'unknown_id',
    );
    expect(unknownDelete.existed, isFalse);
    expect(await dataSource.getLocalMessageById(messageId: 'unknown_id'), isNull);

    // 4. Suppression d'un message présent en local -> isDeleted = true
    final ({bool existed, String? storagePath}) okDelete = await dataSource.markLocalMessageAsDeleted(
      messageId: 'm_edit_1',
    );
    expect(okDelete.existed, isTrue);
    final MessageEntity? deleted = await dataSource.getLocalMessageById(messageId: 'm_edit_1');
    expect(deleted?.isDeleted, isTrue);
    expect(deleted?.decryptedContent, isEmpty);
  });
}
