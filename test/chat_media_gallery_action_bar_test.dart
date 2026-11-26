import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/encrypted_media_attachment.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/media_gallery/chat_media_gallery_action_bar.dart';

MessageViewModel _makeMediaMessage({
  required String id,
  required String senderId,
  required String currentUserId,
}) {
  return MessageViewModel(
    MessageEntity(
      id: id,
      roomId: 'room_1',
      senderId: senderId,
      decryptedContent: '',
      keyFingerprint: 'fp',
      createdAt: '2026-11-26T09:00:00.000Z',
      attachment: EncryptedMediaAttachment(
        storagePath: '$senderId/$id.jpg.enc',
        fileKeyBase64: 'key==',
        nonceBase64: 'nonce==',
        fileName: '$id.jpg',
        fileSize: 1024,
        mimeType: 'image/jpeg',
      ),
    ),
    currentUserId: currentUserId,
  );
}

void main() {
  testWidgets('ChatMediaGalleryActionBar enables both Download and Delete when all items belong to current user', (
    WidgetTester tester,
  ) async {
    bool downloaded = false;
    bool deleted = false;

    final List<MessageViewModel> ownSelection = <MessageViewModel>[
      _makeMediaMessage(id: 'm1', senderId: 'me', currentUserId: 'me'),
      _makeMediaMessage(id: 'm2', senderId: 'me', currentUserId: 'me'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatMediaGalleryActionBar(
            selectedMessages: ownSelection,
            isBusy: false,
            onDownloadSelected: () {
              downloaded = true;
            },
            onDeleteSelected: () {
              deleted = true;
            },
          ),
        ),
      ),
    );

    expect(find.text('Télécharger (2)'), findsOneWidget);
    expect(find.text('Supprimer (2)'), findsOneWidget);
    expect(
      find.text('La suppression est désactivée car la sélection contient un média d’un autre membre.'),
      findsNothing,
    );

    await tester.tap(find.text('Télécharger (2)'));
    expect(downloaded, isTrue);

    await tester.tap(find.text('Supprimer (2)'));
    expect(deleted, isTrue);
  });

  testWidgets('ChatMediaGalleryActionBar disables Delete (Option A) when selection includes another member media', (
    WidgetTester tester,
  ) async {
    bool downloaded = false;
    bool deleted = false;

    final List<MessageViewModel> mixedSelection = <MessageViewModel>[
      _makeMediaMessage(id: 'm1', senderId: 'me', currentUserId: 'me'),
      _makeMediaMessage(id: 'm2', senderId: 'bob', currentUserId: 'me'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatMediaGalleryActionBar(
            selectedMessages: mixedSelection,
            isBusy: false,
            onDownloadSelected: () {
              downloaded = true;
            },
            onDeleteSelected: () {
              deleted = true;
            },
          ),
        ),
      ),
    );

    expect(
      find.text('La suppression est désactivée car la sélection contient un média d’un autre membre.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Télécharger (2)'));
    expect(downloaded, isTrue);

    await tester.tap(find.text('Supprimer (2)'));
    expect(deleted, isFalse);
  });
}
