import 'package:dart_either/dart_either.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/encrypted_media_attachment.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/signals/chat_signals.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_context_menu_action_button.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_delete_media_dialog.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_delete_message_dialog.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_edit_message_dialog.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_pin_message_confirm_dialog.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_quick_reaction_bar.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/save_image_to_gallery_use_case.dart';
import 'package:rose_gold_app_messenger/features/moderation/presentation/widgets/report_message_bottom_sheet.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';
import 'package:signals_flutter/signals_flutter.dart';

class ChatMessageContextMenu extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final ChatSignals chatSignals = kGetIt<ChatSignals>();
    final ThemeData theme = Theme.of(context);
    final ChatThemeExtension chatTheme = theme.extension<ChatThemeExtension>() ?? .light;

    return SignalBuilder(
      builder: (_) {
        final MessageViewModel? selectedMessage = chatSignals.selectedMessage;

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: selectedMessage == null
              ? const SizedBox.shrink()
              : Stack(
                  key: ValueKey<String>(selectedMessage.id),
                  children: <Widget>[
                    /// Fondu noir à l'arrière (ferme le menu au tap)
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: .opaque,
                        onTap: chatSignals.clearSelectedMessage,
                        child: DecoratedBox(
                          decoration: chatTheme.contextMenuBackdropDecoration,
                        ),
                      ),
                    ),

                    /// Menu contextuel sur le côté droit de l'écran (actions)
                    Align(
                      alignment: .centerRight,
                      child: Padding(
                        padding: .only(right: AppSpacing.spaceSm.value),
                        child: Container(
                          width: 228,
                          padding: .symmetric(
                            horizontal: AppSpacing.spaceSm.value,
                            vertical: AppSpacing.spaceSm.value,
                          ),
                          decoration: chatTheme.contextMenuDecoration,
                          child: Column(
                            mainAxisSize: .min,
                            crossAxisAlignment: .stretch,
                            spacing: AppSpacing.space2xs.value,
                            children: <Widget>[
                              ChatContextMenuActionButton(
                                icon: Icons.reply_rounded,
                                label: 'Répondre',
                                onTap: () => chatSignals.setReplyTo(selectedMessage),
                              ),
                              if (selectedMessage.isMe && !selectedMessage.isDeleted && selectedMessage.content.isNotEmpty)
                                ChatContextMenuActionButton(
                                  icon: Icons.edit_outlined,
                                  label: 'Éditer',
                                  onTap: () async {
                                    chatSignals.clearSelectedMessage();
                                    await ChatEditMessageDialog.show(context, message: selectedMessage);
                                  },
                                ),
                              if (selectedMessage.isMe && !selectedMessage.isDeleted)
                                ChatContextMenuActionButton(
                                  icon: Icons.delete_outline_rounded,
                                  label: 'Supprimer',
                                  isDestructive: true,
                                  onTap: () async {
                                    chatSignals.clearSelectedMessage();
                                    await ChatDeleteMessageDialog.show(context, message: selectedMessage);
                                  },
                                ),
                              if (chatSignals.isCurrentUserRoomOwner.value)
                                ChatContextMenuActionButton(
                                  icon: chatSignals.pinnedMessage.value?.messageId == selectedMessage.id
                                      ? Icons.push_pin_rounded
                                      : Icons.push_pin_outlined,
                                  label: chatSignals.pinnedMessage.value?.messageId == selectedMessage.id
                                      ? 'Désépingler'
                                      : 'Épingler',
                                  onTap: () async {
                                    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
                                    final bool isAlreadyPinned =
                                        chatSignals.pinnedMessage.value?.messageId == selectedMessage.id;
                                    final bool hasExistingPin = chatSignals.pinnedMessage.value != null;
                                    chatSignals.clearSelectedMessage();

                                    if (isAlreadyPinned) {
                                      final bool ok = await chatSignals.unpinMessage();
                                      if (ok) {
                                        messenger.showSnackBar(
                                          const SnackBar(
                                            content: Text('Message désépinglé'),
                                            behavior: .floating,
                                          ),
                                        );
                                      }
                                      return;
                                    }

                                    final bool confirmed = await ChatPinMessageConfirmDialog.show(
                                      context,
                                      hasExistingPin: hasExistingPin,
                                    );
                                    if (!confirmed) {
                                      return;
                                    }

                                    final bool ok = await chatSignals.pinMessage(selectedMessage);
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          ok ? 'Message épinglé en haut du salon' : 'Impossible d’épingler ce message',
                                        ),
                                        behavior: .floating,
                                      ),
                                    );
                                  },
                                ),
                              if (selectedMessage.isImage && selectedMessage.attachment != null)
                                ChatContextMenuActionButton(
                                  icon: Icons.download_rounded,
                                  label: 'Enregistrer l’image',
                                  onTap: () async {
                                    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
                                    final EncryptedMediaAttachment attachment = selectedMessage.attachment!;
                                    final String messageId = selectedMessage.id;
                                    chatSignals.clearSelectedMessage();

                                    final Uint8List? bytes = await chatSignals.getOrDownloadMedia(
                                      attachment,
                                      messageId: messageId,
                                    );
                                    if (bytes == null) {
                                      messenger.showSnackBar(
                                        const SnackBar(
                                          content: Text('Média supprimé par son propriétaire'),
                                          behavior: .floating,
                                        ),
                                      );
                                      return;
                                    }

                                    final Either<Failure, void> saveResult = await kGetIt<SaveImageToGalleryUseCase>()(
                                      bytes: bytes,
                                      fileName: attachment.fileName,
                                    );
                                    saveResult.fold(
                                      ifLeft: (Failure failure) {
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Text(failure.message),
                                            behavior: .floating,
                                          ),
                                        );
                                      },
                                      ifRight: (_) {
                                        messenger.showSnackBar(
                                          const SnackBar(
                                            content: Text('Image enregistrée dans votre photothèque'),
                                            behavior: .floating,
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                              if (selectedMessage.isMe && selectedMessage.hasMedia && !selectedMessage.isMediaDeleted)
                                ChatContextMenuActionButton(
                                  icon: Icons.delete_outline_rounded,
                                  label: 'Supprimer le média',
                                  isDestructive: true,
                                  onTap: () async {
                                    chatSignals.clearSelectedMessage();
                                    await ChatDeleteMediaDialog.show(context, message: selectedMessage);
                                  },
                                ),
                              if (!selectedMessage.isMe)
                                ChatContextMenuActionButton(
                                  icon: Icons.flag_outlined,
                                  label: 'Signaler',
                                  isDestructive: true,
                                  onTap: () async {
                                    final String roomId = chatSignals.currentRoomId.value ?? '';
                                    chatSignals.clearSelectedMessage();
                                    await ReportMessageBottomSheet.show(context, message: selectedMessage, roomId: roomId);
                                  },
                                ),
                              const Divider(height: 8),
                              ChatContextMenuActionButton(
                                icon: Icons.close_rounded,
                                label: 'Annuler',
                                onTap: chatSignals.clearSelectedMessage,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    /// Barre d'emotes en bas de l'écran pour tous les messages
                    Align(
                      alignment: .bottomCenter,
                      child: Padding(
                        padding: .symmetric(
                          horizontal: AppSpacing.spaceMd.value,
                          vertical: AppSpacing.spaceMd.value,
                        ),
                        child: ChatQuickReactionBar(messageId: selectedMessage.id),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
