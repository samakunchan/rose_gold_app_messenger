import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_date_separator.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_empty_view.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_message_bubble.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/e2ee_security_banner.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';

sealed class _ChatTimelineEntry {
  const new();
}

final class _SecurityBannerEntry extends _ChatTimelineEntry {
  const new();
}

final class _DateSeparatorEntry extends _ChatTimelineEntry {
  const new({required this.dayKey, required this.label});

  final String dayKey;
  final String label;
}

final class _MessageItemEntry extends _ChatTimelineEntry {
  const new({required this.message});

  final MessageViewModel message;
}

class ChatMessagesList extends StatelessWidget {
  const new({required this.messages, required this.scrollController, this.referenceNow, super.key});

  final List<MessageViewModel> messages;
  final ScrollController scrollController;
  final DateTime? referenceNow;

  List<_ChatTimelineEntry> _buildTimelineEntries({
    required DateTime now,
    required String localeCode,
  }) {
    final List<_ChatTimelineEntry> entries = <_ChatTimelineEntry>[
      const _SecurityBannerEntry(),
    ];

    String? currentDayKey;
    for (final MessageViewModel message in messages) {
      final String dayKey = message.calendarDayKey;
      if (dayKey != currentDayKey) {
        currentDayKey = dayKey;
        entries.add(
          _DateSeparatorEntry(
            dayKey: dayKey,
            label: message.formatDateHeader(
              localeCode: localeCode,
              referenceNow: now,
            ),
          ),
        );
      }
      entries.add(_MessageItemEntry(message: message));
    }

    return entries;
  }

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) {
      return const Column(
        children: <Widget>[
          E2eeSecurityBanner(),
          Expanded(child: ChatEmptyView()),
        ],
      );
    }

    final DateTime now = referenceNow ?? DateTime.now();
    final String localeCode = Localizations.localeOf(context).languageCode;
    final List<_ChatTimelineEntry> entries = _buildTimelineEntries(
      now: now,
      localeCode: localeCode,
    );

    return ListView.builder(
      controller: scrollController,
      reverse: true,
      padding: .only(top: AppSpacing.spaceSm.value, bottom: AppSpacing.spaceMd.value),
      itemCount: entries.length,
      itemBuilder: (BuildContext context, int index) {
        final _ChatTimelineEntry entry = entries[entries.length - 1 - index];
        return switch (entry) {
          _SecurityBannerEntry() => const E2eeSecurityBanner(key: ValueKey<String>('e2ee_banner')),
          _DateSeparatorEntry(:final String dayKey, :final String label) => ChatDateSeparator(
            key: ValueKey<String>('date_header_$dayKey'),
            label: label,
          ),
          _MessageItemEntry(:final MessageViewModel message) => ChatMessageBubble(key: ValueKey<String>(message.id), message: message),
        };
      },
    );
  }
}
