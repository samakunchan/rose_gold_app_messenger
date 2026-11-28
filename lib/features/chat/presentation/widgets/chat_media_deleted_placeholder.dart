import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';

class ChatMediaDeletedPlaceholder extends StatelessWidget {
  const new({
    required this.isMe,
    super.key,
  });

  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ChatThemeExtension chatTheme = theme.extension<ChatThemeExtension>() ?? .light;

    final Color textColor = isMe ? chatTheme.outgoingTextColor.withValues(alpha: 0.85) : theme.colorScheme.onSurfaceVariant;

    return Container(
      width: 230,
      padding: .symmetric(
        horizontal: AppSpacing.spaceSm.value + 2,
        vertical: AppSpacing.spaceSm.value,
      ),
      decoration: BoxDecoration(
        color: isMe ? Colors.white.withValues(alpha: 0.15) : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
        borderRadius: .circular(AppRadius.card.value),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: .min,
        spacing: AppSpacing.spaceXs.value + 2,
        children: <Widget>[
          Icon(
            Icons.hide_image_outlined,
            size: 20,
            color: textColor,
          ),
          Expanded(
            child: Text(
              isMe ? 'Vous avez supprimé votre média' : 'Média supprimé par son propriétaire',
              style: theme.textTheme.bodySmall?.copyWith(
                fontStyle: .italic,
                color: textColor,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
