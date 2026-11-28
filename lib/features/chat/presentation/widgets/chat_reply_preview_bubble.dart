import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/message_reply_entity.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';

class ChatReplyPreviewBubble extends StatelessWidget {
  const new({
    required this.reply,
    required this.isMe,
    required this.currentUserId,
    required this.messageSenderId,
    super.key,
  });

  final MessageReplyEntity reply;
  final bool isMe;
  final String currentUserId;
  final String messageSenderId;

  String _resolveDisplayName() {
    final bool isReplyAuthorMe =
        (reply.senderId != null && reply.senderId == currentUserId) ||
        (reply.senderId == null && isMe && reply.senderName.toLowerCase() == 'moi');
    final bool isSelfReply =
        (reply.senderId != null && reply.senderId == messageSenderId) || (reply.senderId == null && reply.senderName.toLowerCase() == 'moi');

    if (isReplyAuthorMe) {
      return isSelfReply ? 'Moi-même' : 'Moi';
    }

    final String actualName = reply.senderName.toLowerCase() == 'moi' ? 'Utilisateur' : reply.senderName;
    if (isSelfReply) {
      return '$actualName (à lui-même)';
    }
    return actualName;
  }

  String _resolveReplyText() {
    String text = reply.text;
    if (text.startsWith('{') && text.contains('"text"')) {
      try {
        final dynamic decoded = jsonDecode(text);
        if (decoded is Map && decoded.containsKey('text')) {
          text = (decoded['text'] as String?) ?? text;
        }
      } on Exception {
        // Ignorer si le format n'est pas un JSON valide
      }
    }
    return text.isNotEmpty ? text : 'Message';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    final BorderRadius bubbleBorderRadius = BorderRadius.only(
      topLeft: const Radius.circular(14),
      topRight: const Radius.circular(14),
      bottomLeft: Radius.circular(isMe ? 14 : 4),
      bottomRight: Radius.circular(isMe ? 4 : 14),
    );

    final String authorName = _resolveDisplayName();

    return Container(
      margin: .only(bottom: AppSpacing.space2xs.value + 2),
      padding: .symmetric(
        horizontal: AppSpacing.spaceSm.value + 2,
        vertical: AppSpacing.spaceXs.value,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: bubbleBorderRadius,
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 1)),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          spacing: AppSpacing.spaceXs.value + 2,
          children: <Widget>[
            Container(
              width: 3.5,
              decoration: BoxDecoration(color: theme.colorScheme.primary, borderRadius: .circular(2)),
            ),
            Flexible(
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .start,
                spacing: 2,
                children: <Widget>[
                  Row(
                    mainAxisSize: .min,
                    spacing: 4,
                    children: <Widget>[
                      Icon(Icons.reply_rounded, size: 13, color: theme.colorScheme.primary),
                      Flexible(
                        child: Text(
                          authorName,
                          style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.primary, fontWeight: .bold),
                          maxLines: 1,
                          overflow: .ellipsis,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    _resolveReplyText(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontSize: 12.5,
                      height: 1.3,
                      fontWeight: .w500,
                    ),
                    maxLines: 2,
                    overflow: .ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
