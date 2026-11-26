import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/pinned_message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_pin_message_confirm_dialog.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_pinned_message_detail_dialog.dart';

void main() {
  test('PinnedMessageEntity serializes and deserializes cleanly', () {
    const PinnedMessageEntity original = PinnedMessageEntity(
      messageId: 'msg_1',
      senderId: 'owner_1',
      senderName: 'Alice',
      text: 'Réunion demain à 10h !',
      pinnedAt: '2026-11-26T15:00:00.000Z',
    );

    final Map<String, dynamic> json = original.toJson();
    final PinnedMessageEntity restored = PinnedMessageEntity.fromJson(json);

    expect(restored, equals(original));
    expect(json['message_id'], equals('msg_1'));
    expect(json['text'], equals('Réunion demain à 10h !'));
  });

  test('MessageViewModel.toPinnedMessageEntity builds snapshot from message content', () {
    const MessageEntity entity = MessageEntity(
      id: 'msg_42',
      roomId: 'room_1',
      senderId: 'owner_1',
      senderUsername: 'Alice',
      decryptedContent: 'Bienvenue dans le salon !',
      keyFingerprint: 'fp',
      createdAt: '2026-11-26T14:00:00.000Z',
    );
    final MessageViewModel vm = MessageViewModel(entity, currentUserId: 'owner_1');
    final PinnedMessageEntity pinned = vm.toPinnedMessageEntity();

    expect(pinned.messageId, equals('msg_42'));
    expect(pinned.senderId, equals('owner_1'));
    expect(pinned.senderName, equals('Alice'));
    expect(pinned.text, equals('Bienvenue dans le salon !'));
    expect(pinned.pinnedAt.isNotEmpty, isTrue);
  });

  testWidgets('ChatPinMessageConfirmDialog adapts message when a pin already exists', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ChatPinMessageConfirmDialog(hasExistingPin: true),
        ),
      ),
    );

    expect(find.text('Épingler ce message ?'), findsOneWidget);
    expect(find.textContaining('remplacera le message actuellement épinglé'), findsOneWidget);
  });

  testWidgets('ChatPinnedMessageDetailDialog shows Unpin only for room owner', (WidgetTester tester) async {
    const PinnedMessageEntity pin = PinnedMessageEntity(
      messageId: 'msg_1',
      senderId: 'owner_1',
      senderName: 'Alice',
      text: 'Annonce importante',
      pinnedAt: '2026-11-26T15:00:00.000Z',
    );

    // Non-owner: pas de bouton Désépingler
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ChatPinnedMessageDetailDialog(
            pinnedMessage: pin,
            authorDisplayName: 'Alice',
            isRoomOwner: false,
          ),
        ),
      ),
    );

    expect(find.text('Annonce importante'), findsOneWidget);
    expect(find.text('Désépingler'), findsNothing);
    expect(find.text('Fermer'), findsOneWidget);

    // Owner: bouton Désépingler visible et fonctionnel
    bool unpinned = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatPinnedMessageDetailDialog(
            pinnedMessage: pin,
            authorDisplayName: 'Moi',
            isRoomOwner: true,
            onUnpin: () {
              unpinned = true;
            },
          ),
        ),
      ),
    );

    expect(find.text('Désépingler'), findsOneWidget);
    await tester.tap(find.text('Désépingler'));
    expect(unpinned, isTrue);
  });
}
