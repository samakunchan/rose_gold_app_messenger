import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/signals/chat_signals.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';
import 'package:signals_flutter/signals_flutter.dart';

class ChatReplyBanner extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ChatSignals chatSignals = kGetIt<ChatSignals>();

    return SignalBuilder(
      builder: (_) {
        final MessageViewModel? replyingTo = chatSignals.replyingToMessage.value;
        if (replyingTo == null) {
          return const SizedBox.shrink();
        }

        return Container(
          padding: .symmetric(
            horizontal: AppSpacing.spaceMd.value,
            vertical: AppSpacing.spaceXs.value,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            border: Border(
              top: BorderSide(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
              left: BorderSide(color: theme.colorScheme.primary, width: 3.5),
            ),
          ),
          child: Row(
            spacing: AppSpacing.spaceSm.value,
            children: <Widget>[
              Icon(Icons.reply_rounded, size: 20, color: theme.colorScheme.primary),
              Expanded(
                child: Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .start,
                  spacing: 2,
                  children: <Widget>[
                    Text(
                      replyingTo.isMe ? 'Répondre à soi-même' : 'Répondre à ${replyingTo.senderUsername}',
                      style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: .bold),
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                    Text(
                      replyingTo.replyPreviewText,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                tooltip: 'Annuler la réponse',
                padding: .zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: chatSignals.cancelReply,
              ),
            ],
          ),
        );
      },
    );
  }
}
