import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';

class TrustLevelTwoWarningDialog extends StatelessWidget {
  const new({this.lastReason, super.key});

  final String? lastReason;

  static Future<void> show(
    BuildContext context, {
    String? lastReason,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => TrustLevelTwoWarningDialog(lastReason: lastReason),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String? trimmedReason = lastReason?.trim();

    return AlertDialog(
      title: Row(
        spacing: AppSpacing.spaceSm.value,
        children: <Widget>[
          Icon(Icons.warning_amber_rounded, color: theme.colorScheme.error),
          Expanded(
            child: Text(
              'Avertissement · Niveau 2 / 5',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: .bold),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        spacing: AppSpacing.spaceSm.value,
        children: <Widget>[
          Text(
            'Votre indice de confiance est descendu au Niveau 2 (Fragile).',
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: .w600),
          ),
          Text(
            'Attention : au prochain message modéré ou signalement validé (Niveau 1), '
            'l’envoi de messages et d’invitations sera automatiquement bloqué pendant 24 heures.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          if (trimmedReason != null && trimmedReason.isNotEmpty)
            Container(
              width: .infinity,
              padding: .all(AppSpacing.spaceSm.value),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer.withValues(alpha: 0.35),
                borderRadius: .circular(AppRadius.sm.value),
              ),
              child: Text(
                'Motif : $trimmedReason',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: .w600,
                ),
              ),
            ),
        ],
      ),
      actions: <Widget>[
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('J’ai compris'),
        ),
      ],
    );
  }
}
