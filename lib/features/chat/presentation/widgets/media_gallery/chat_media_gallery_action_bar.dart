import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';

class ChatMediaGalleryActionBar extends StatelessWidget {
  const new({
    required this.selectedMessages,
    required this.isBusy,
    required this.onDownloadSelected,
    required this.onDeleteSelected,
    super.key,
  });

  final List<MessageViewModel> selectedMessages;
  final bool isBusy;
  final VoidCallback onDownloadSelected;
  final VoidCallback onDeleteSelected;

  @override
  Widget build(BuildContext context) {
    if (selectedMessages.isEmpty) {
      return const SizedBox.shrink();
    }

    final ThemeData theme = Theme.of(context);
    final int count = selectedMessages.length;
    final bool canDeleteAllSelected = selectedMessages.every((MessageViewModel m) => m.isMe);

    return Container(
      padding: .fromLTRB(
        AppSpacing.spaceMd.value,
        AppSpacing.spaceSm.value,
        AppSpacing.spaceMd.value,
        AppSpacing.spaceMd.value,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: .min,
        spacing: AppSpacing.spaceXs.value + 2,
        children: <Widget>[
          if (!canDeleteAllSelected)
            Row(
              mainAxisAlignment: .center,
              spacing: AppSpacing.spaceXs.value,
              children: <Widget>[
                Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                Flexible(
                  child: Text(
                    'La suppression est désactivée car la sélection contient un média d’un autre membre.',
                    textAlign: .center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          Row(
            spacing: AppSpacing.spaceSm.value,
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: isBusy ? null : onDownloadSelected,
                  icon: isBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_rounded, size: 18),
                  label: Text('Télécharger ($count)'),
                ),
              ),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    side: BorderSide(
                      color: canDeleteAllSelected && !isBusy
                          ? theme.colorScheme.error.withValues(alpha: 0.65)
                          : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                    ),
                  ),
                  onPressed: (!isBusy && canDeleteAllSelected) ? onDeleteSelected : null,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text('Supprimer ($count)'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
