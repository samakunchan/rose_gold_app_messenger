import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/encrypted_media_attachment.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/signals/chat_signals.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_full_screen_image_viewer.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';

class ChatMediaGalleryTile extends StatelessWidget {
  const new({
    required this.message,
    required this.isSelectionMode,
    required this.isSelected,
    required this.onToggleSelection,
    required this.onEnterSelection,
    super.key,
  });

  final MessageViewModel message;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback onToggleSelection;
  final VoidCallback onEnterSelection;

  String _formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes o';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} Ko';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} Mo';
  }

  @override
  Widget build(BuildContext context) {
    final EncryptedMediaAttachment? attachment = message.attachment;
    if (attachment == null) {
      return const SizedBox.shrink();
    }

    final ThemeData theme = Theme.of(context);
    final ChatSignals signals = kGetIt<ChatSignals>();

    return FutureBuilder<Uint8List?>(
      future: signals.getOrDownloadMedia(attachment, messageId: message.id),
      builder: (BuildContext context, AsyncSnapshot<Uint8List?> snapshot) {
        final Uint8List? bytes = snapshot.data;
        final bool isLoading = snapshot.connectionState == ConnectionState.waiting;

        return GestureDetector(
          onLongPress: isSelectionMode ? onToggleSelection : onEnterSelection,
          onTap: () {
            if (isSelectionMode) {
              onToggleSelection();
              return;
            }
            if (message.isImage && bytes != null) {
              ChatFullScreenImageViewer.show(
                context,
                imageBytes: bytes,
                title: attachment.fileName,
              );
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              borderRadius: .circular(AppRadius.card.value),
              border: Border.all(
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant.withValues(alpha: 0.35),
                width: isSelected ? 2.5 : 1,
              ),
            ),
            child: ClipRRect(
              borderRadius: .circular(AppRadius.card.value - (isSelected ? 2 : 0)),
              child: Stack(
                fit: .expand,
                children: <Widget>[
                  if (isLoading)
                    ColoredBox(
                      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                      child: const Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    )
                  else if (bytes == null || snapshot.hasError)
                    ColoredBox(
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: Center(
                        child: Icon(
                          Icons.hide_image_outlined,
                          color: theme.colorScheme.onSurfaceVariant,
                          size: 26,
                        ),
                      ),
                    )
                  else if (message.isImage)
                    Image.memory(bytes, fit: .cover)
                  else
                    ColoredBox(
                      color: theme.colorScheme.surfaceContainerHigh,
                      child: Padding(
                        padding: .all(AppSpacing.spaceSm.value),
                        child: Column(
                          mainAxisAlignment: .center,
                          spacing: AppSpacing.spaceXs.value,
                          children: <Widget>[
                            Icon(
                              Icons.play_circle_fill_rounded,
                              size: 36,
                              color: theme.colorScheme.primary,
                            ),
                            Text(
                              attachment.fileName,
                              maxLines: 1,
                              overflow: .ellipsis,
                              textAlign: .center,
                              style: theme.textTheme.labelSmall?.copyWith(fontWeight: .w600),
                            ),
                            Text(
                              _formatFileSize(attachment.fileSize),
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  /// Bandeau discret en bas : auteur + horodatage relatif
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: .topCenter,
                          end: .bottomCenter,
                          colors: <Color>[
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.72),
                          ],
                        ),
                      ),
                      child: Padding(
                        padding: const .fromLTRB(8, 16, 8, 6),
                        child: Row(
                          mainAxisAlignment: .spaceBetween,
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                message.senderUsername,
                                maxLines: 1,
                                overflow: .ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: .w600,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            if (message.isMe)
                              const Icon(
                                Icons.person_outline_rounded,
                                size: 13,
                                color: Colors.white70,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  /// Voile léger et pastille de sélection en mode multi-sélection
                  if (isSelectionMode) ...<Widget>[
                    if (isSelected)
                      ColoredBox(
                        color: theme.colorScheme.primary.withValues(alpha: 0.18),
                      ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: .circle,
                          color: isSelected
                              ? theme.colorScheme.primary
                              : Colors.black.withValues(alpha: 0.45),
                          border: Border.all(
                            color: Colors.white,
                            width: 1.5,
                          ),
                        ),
                        child: isSelected
                            ? Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: theme.colorScheme.onPrimary,
                              )
                            : null,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
