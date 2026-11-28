import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_date_separator.dart';

MessageViewModel _buildMessageAt(DateTime localDateTime, {String id = 'm1'}) {
  return MessageViewModel(
    MessageEntity(
      id: id,
      roomId: 'room_1',
      senderId: 'alice',
      decryptedContent: 'Bonjour',
      keyFingerprint: 'fp',
      createdAt: localDateTime.toUtc().toIso8601String(),
    ),
    currentUserId: 'alice',
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
  });

  test('MessageViewModel.fullDateTime formats as dd/MM/yyyy HH:mm', () {
    final MessageViewModel vm = _buildMessageAt(DateTime(2026, 9, 28, 18, 54));
    expect(vm.fullDateTime, equals('28/09/2026 18:54'));
  });

  test('MessageViewModel.formatDateHeader dynamically formats in French via l10n, timeago and intl', () {
    final DateTime referenceNow = DateTime(2026, 11, 26, 0, 10);

    final MessageViewModel todayMsg = _buildMessageAt(DateTime(2026, 11, 26, 0, 2));
    expect(
      todayMsg.formatDateHeader(localeCode: 'fr', referenceNow: referenceNow),
      equals("Aujourd'hui"),
    );

    final MessageViewModel yesterdayLateMsg = _buildMessageAt(DateTime(2026, 11, 25, 23, 55));
    expect(
      yesterdayLateMsg.formatDateHeader(localeCode: 'fr', referenceNow: referenceNow),
      equals('Hier'),
    );

    final MessageViewModel twoDaysMsg = _buildMessageAt(DateTime(2026, 11, 24, 15, 30));
    expect(
      twoDaysMsg.formatDateHeader(localeCode: 'fr', referenceNow: referenceNow),
      equals('Il y a 2 jours'),
    );

    final MessageViewModel sevenDaysMsg = _buildMessageAt(DateTime(2026, 11, 19, 9));
    expect(
      sevenDaysMsg.formatDateHeader(localeCode: 'fr', referenceNow: referenceNow),
      equals('Il y a 7 jours'),
    );

    final MessageViewModel septemberMsg = _buildMessageAt(DateTime(2026, 9, 28, 18, 54));
    expect(
      septemberMsg.formatDateHeader(localeCode: 'fr', referenceNow: referenceNow),
      equals('28 septembre 2026'),
    );
  });

  test('MessageViewModel.formatDateHeader dynamically adapts when locale switches to English', () {
    final DateTime referenceNow = DateTime(2026, 11, 26, 12);

    final MessageViewModel todayMsg = _buildMessageAt(DateTime(2026, 11, 26, 8));
    expect(
      todayMsg.formatDateHeader(localeCode: 'en', referenceNow: referenceNow),
      equals('Today'),
    );

    final MessageViewModel yesterdayMsg = _buildMessageAt(DateTime(2026, 11, 25, 18));
    expect(
      yesterdayMsg.formatDateHeader(localeCode: 'en', referenceNow: referenceNow),
      equals('Yesterday'),
    );

    final MessageViewModel threeDaysMsg = _buildMessageAt(DateTime(2026, 11, 23, 10));
    expect(
      threeDaysMsg.formatDateHeader(localeCode: 'en', referenceNow: referenceNow),
      equals('3 days ago'),
    );

    final MessageViewModel septemberMsg = _buildMessageAt(DateTime(2026, 9, 28, 18, 54));
    expect(
      septemberMsg.formatDateHeader(localeCode: 'en', referenceNow: referenceNow),
      equals('28 September 2026'),
    );
  });

  testWidgets('ChatDateSeparator renders centered date pill label', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ChatDateSeparator(label: '28 septembre 2026'),
        ),
      ),
    );

    expect(find.text('28 septembre 2026'), findsOneWidget);
  });
}
