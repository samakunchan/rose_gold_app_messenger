import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/pinned_message_entity.dart';

class ChatPinnedMessageDetailDialog extends StatelessWidget {
  const new({
    required this.pinnedMessage,
    required this.authorDisplayName,
    required this.isRoomOwner,
    this.onUnpin,
    super.key,
  });

  final PinnedMessageEntity pinnedMessage;
  final String authorDisplayName;
  final bool isRoomOwner;
  final VoidCallback? onUnpin;

  static Future<void> show(
    BuildContext context, {
    required PinnedMessageEntity pinnedMessage,
    required String authorDisplayName,
    required bool isRoomOwner,
    VoidCallback? onUnpin,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => ChatPinnedMessageDetailDialog(
        pinnedMessage: pinnedMessage,
        authorDisplayName: authorDisplayName,
        isRoomOwner: isRoomOwner,
        onUnpin: onUnpin,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return AlertDialog(
      title: Row(
        spacing: 8,
        children: <Widget>[
          Icon(Icons.push_pin_rounded, size: 20, color: theme.colorScheme.primary),
          Expanded(
            child: Text(
              'Message épinglé · $authorDisplayName',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: .bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: SelectableText(
          pinnedMessage.text.isNotEmpty ? pinnedMessage.text : 'Message',
          style: theme.textTheme.bodyMedium,
        ),
      ),
      actions: <Widget>[
        if (isRoomOwner && onUnpin != null)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
            onPressed: () {
              Navigator.of(context).pop();
              onUnpin!();
            },
            child: const Text('Désépingler'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}
