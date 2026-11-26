import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/pinned_message_entity.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/signals/chat_signals.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_pinned_message_detail_dialog.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ChatPinnedMessageBanner extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ChatSignals chatSignals = kGetIt<ChatSignals>();
    final String currentUserId = kGetIt<SupabaseClient>().auth.currentUser?.id ?? '';

    return SignalBuilder(
      builder: (_) {
        final PinnedMessageEntity? pinned = chatSignals.pinnedMessage.value;
        if (pinned == null) {
          return const SizedBox.shrink();
        }

        final bool isOwner = chatSignals.isCurrentUserRoomOwner.value;
        final String authorName = pinned.senderId == currentUserId ? 'Moi' : pinned.senderName;

        return Material(
          color: theme.colorScheme.surfaceContainerHigh,
          child: InkWell(
            onTap: () {
              unawaited(
                ChatPinnedMessageDetailDialog.show(
                  context,
                  pinnedMessage: pinned,
                  authorDisplayName: authorName,
                  isRoomOwner: isOwner,
                  onUnpin: isOwner ? () => unawaited(chatSignals.unpinMessage()) : null,
                ),
              );
            },
            child: Container(
              width: .infinity,
              padding: .symmetric(
                horizontal: AppSpacing.spaceMd.value,
                vertical: AppSpacing.spaceXs.value + 2,
              ),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: theme.colorScheme.primary, width: 3.5),
                  bottom: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
              ),
              child: Row(
                spacing: AppSpacing.spaceSm.value,
                children: <Widget>[
                  Icon(
                    Icons.push_pin_rounded,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: .min,
                      crossAxisAlignment: .start,
                      spacing: 2,
                      children: <Widget>[
                        Text(
                          'Message épinglé · $authorName',
                          maxLines: 1,
                          overflow: .ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: .bold,
                          ),
                        ),
                        Text(
                          pinned.text.isNotEmpty ? pinned.text : 'Message',
                          maxLines: 2,
                          overflow: .ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isOwner)
                    IconButton(
                      tooltip: 'Désépingler',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      padding: .zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      onPressed: () {
                        unawaited(chatSignals.unpinMessage());
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
