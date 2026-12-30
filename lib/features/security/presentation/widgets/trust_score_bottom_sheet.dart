import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/widgets/user_trust_score_card.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';

class TrustScoreBottomSheet extends StatelessWidget {
  const new({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const TrustScoreBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return SafeArea(
      child: SingleChildScrollView(
        padding: .only(
          left: AppSpacing.spaceLg.value,
          right: AppSpacing.spaceLg.value,
          bottom: AppSpacing.spaceLg.value,
        ),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          spacing: AppSpacing.spaceMd.value,
          children: <Widget>[
            Text(
              'Mon indice de confiance',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: .bold),
            ),
            const UserTrustScoreCard(),
            Container(
              padding: .all(AppSpacing.spaceMd.value),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
                borderRadius: .circular(AppRadius.md.value),
              ),
              child: Column(
                crossAxisAlignment: .start,
                spacing: AppSpacing.spaceXs.value,
                children: <Widget>[
                  Text(
                    'Comment fonctionne l’échelle (Niveau 5 → Niveau 1) ?',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: .bold),
                  ),
                  Text(
                    '• Niveau 5 (Confiant) : niveau initial accordé par défaut.\n'
                    '• Baisse (-1 niveau) : lorsqu’un message est supprimé par le bot de sécurité ou qu’un signalement à votre encontre est avéré.\n'
                    '• Remontée (+1 niveau) : progressivement en échangeant des messages sains sans nouvel incident.\n'
                    '• Niveau 1 (Pas du tout confiant) : l’envoi de messages et d’invitations est automatiquement suspendu pendant 24 heures.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.45,
                    ),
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
