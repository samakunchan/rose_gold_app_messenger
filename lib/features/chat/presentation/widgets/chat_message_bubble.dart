import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/signals/chat_signals.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_blocked_message_banner.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_media_attachment_bubble.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_message_content_text.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_reactions_row.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_reply_preview_bubble.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/rooms/presentation/widgets/monogram_user.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/signals/security_signals.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';
import 'package:signals_flutter/signals_flutter.dart';

class ChatMessageBubble extends StatelessWidget {
  const new({required this.message, super.key});

  final MessageViewModel message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ChatThemeExtension chatTheme = theme.extension<ChatThemeExtension>() ?? .light;
    final ChatSignals chatSignals = kGetIt<ChatSignals>();
    final SecuritySignals securitySignals = kGetIt<SecuritySignals>();
    final bool isMe = message.isMe;

    final Color textColor = isMe ? chatTheme.outgoingTextColor : chatTheme.incomingTextColor;
    final Color usernameColor = isMe ? textColor.withValues(alpha: 0.9) : theme.colorScheme.primary;

    return SignalBuilder(
      builder: (_) {
        final bool isSelected = chatSignals.selectedMessageId.value == message.id;

        // Vérifie si l'auteur du message est bloqué
        final bool isSenderBlocked = !isMe && securitySignals.isUserBlocked(message.senderId);
        final bool isRevealed = chatSignals.revealedBlockedMessageIds.value.contains(message.id);

        if (isSenderBlocked && !isRevealed) {
          return ChatBlockedMessageBanner(message: message);
        }

        final BoxDecoration bubbleDecoration = isMe
            ? (isSelected
                  ? chatTheme.selectedOutgoingBubbleDecoration
                  : BoxDecoration(
                      gradient: chatTheme.outgoingBubbleGradient,
                      borderRadius: chatTheme.outgoingBorderRadius,
                      border: chatTheme.outgoingBorder,
                      boxShadow: chatTheme.outgoingShadows,
                    ))
            : (isSelected
                  ? chatTheme.selectedIncomingBubbleDecoration
                  : BoxDecoration(
                      color: chatTheme.incomingBubbleColor,
                      borderRadius: chatTheme.incomingBorderRadius,
                      border: chatTheme.incomingBorder,
                      boxShadow: chatTheme.incomingShadows,
                    ));

        return Padding(
          padding: .symmetric(horizontal: AppSpacing.spaceMd.value, vertical: AppSpacing.spaceXs.value),
          child: Row(
            mainAxisAlignment: isMe ? .end : .start,
            crossAxisAlignment: .end,
            spacing: AppSpacing.spaceSm.value,
            children: <Widget>[
              if (!isMe) MonogramUser(username: message.senderUsername, avatarUrl: message.senderAvatarUrl, size: 34),
              Flexible(
                child: GestureDetector(
                  onLongPress: message.isDeleted ? null : () => chatSignals.toggleSelectedMessage(message.id),
                  onTap: isSelected ? chatSignals.clearSelectedMessage : null,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
                    child: Column(
                      crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (message.hasReply && !message.isDeleted)
                          ChatReplyPreviewBubble(
                            reply: message.replyTo!,
                            isMe: isMe,
                            currentUserId: message.currentUserId,
                            messageSenderId: message.senderId,
                          ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                          padding: .symmetric(horizontal: AppSpacing.spaceLg.value, vertical: AppSpacing.spaceSm.value),
                          decoration: bubbleDecoration,
                          child: Column(
                            crossAxisAlignment: isMe ? .end : .start,
                            mainAxisSize: .min,
                            spacing: AppSpacing.spaceXs.value,
                            children: <Widget>[
                              /// Expediteur (+ Bouton Masquer si utilisateur bloqué et message révélé)
                              Row(
                                mainAxisSize: .min,
                                spacing: AppSpacing.spaceXs.value,
                                children: <Widget>[
                                  Text(
                                    message.senderUsername,
                                    style: theme.textTheme.labelMedium?.copyWith(color: usernameColor, fontWeight: .bold),
                                  ),
                                  Text(
                                    message.fullDateTime,
                                    style: theme.textTheme.labelSmall?.copyWith(color: textColor.withValues(alpha: 0.7)),
                                  ),
                                  if (message.isEdited && !message.isDeleted)
                                    Text(
                                      '· modifié',
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: textColor.withValues(alpha: 0.7),
                                        fontStyle: .italic,
                                      ),
                                    ),
                                  if (isSenderBlocked && isRevealed) ...<Widget>[
                                    const SizedBox(width: 4),
                                    InkWell(
                                      borderRadius: .circular(AppRadius.xs.value),
                                      onTap: () => chatSignals.hideBlockedMessage(message.id),
                                      child: Padding(
                                        padding: const .symmetric(horizontal: 4, vertical: 2),
                                        child: Row(
                                          mainAxisSize: .min,
                                          spacing: 2,
                                          children: <Widget>[
                                            Icon(
                                              Icons.visibility_off_outlined,
                                              size: 13,
                                              color: textColor.withValues(alpha: 0.8),
                                            ),
                                            Text(
                                              'Masquer',
                                              style: theme.textTheme.labelSmall?.copyWith(
                                                color: textColor.withValues(alpha: 0.8),
                                                decoration: TextDecoration.underline,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),

                              /// Message supprimé par son propriétaire ou par le bot de sécurité
                              if (message.isDeleted)
                                Row(
                                  mainAxisSize: .min,
                                  spacing: AppSpacing.spaceXs.value + 2,
                                  children: <Widget>[
                                    Icon(
                                      message.isModeratedByBot ? Icons.shield_outlined : Icons.block_rounded,
                                      size: 15,
                                      color: textColor.withValues(alpha: 0.75),
                                    ),
                                    Flexible(
                                      child: Text(
                                        message.isModeratedByBot
                                            ? (message.moderationReason != null
                                                  ? 'Message supprimé par le bot de sécurité (${message.moderationReason})'
                                                  : 'Message supprimé par le bot de sécurité')
                                            : (isMe ? 'Vous avez supprimé votre message' : 'Message supprimé par son propriétaire'),
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: textColor.withValues(alpha: 0.8),
                                          fontStyle: .italic,
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              else ...<Widget>[
                                /// Si c'est une image
                                if (message.hasMedia) ChatMediaAttachmentBubble(message: message),

                                /// Si c'est un message
                                if (message.content.isNotEmpty)
                                  Container(
                                    padding: isSelected
                                        ? .symmetric(horizontal: AppSpacing.spaceXs.value, vertical: AppSpacing.space2xs.value)
                                        : .zero,
                                    decoration: isSelected
                                        ? (isMe
                                              ? chatTheme.selectedOutgoingTextHighlightDecoration
                                              : chatTheme.selectedIncomingTextHighlightDecoration)
                                        : null,
                                    child: ChatMessageContentText(
                                      content: message.content,
                                      baseStyle: theme.textTheme.bodyMedium?.copyWith(
                                        color: textColor,
                                        fontWeight: isSelected ? .w600 : null,
                                      ),
                                    ),
                                  ),
                              ],
                              if (isMe && !message.isDeleted)
                                Icon(
                                  message.isRead ? Icons.done_all : Icons.done,
                                  size: 14,
                                  color: textColor.withValues(alpha: message.isRead ? 1.0 : 0.7),
                                ),
                            ],
                          ),
                        ),
                        if (message.hasReactions && !message.isDeleted) ChatReactionsRow(message: message),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
