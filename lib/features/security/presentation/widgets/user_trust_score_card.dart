import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/signals/security_signals.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/view_models/user_trust_score_view_model.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';
import 'package:signals_flutter/signals_flutter.dart';

class UserTrustScoreCard extends StatefulWidget {
  const new({super.key});

  @override
  State<UserTrustScoreCard> createState() => _UserTrustScoreCardState();
}

class _UserTrustScoreCardState extends State<UserTrustScoreCard> {
  @override
  void initState() {
    super.initState();
    if (kGetIt.isRegistered<SecuritySignals>()) {
      kGetIt<SecuritySignals>().ensureMyTrustScoreSubscription();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kGetIt.isRegistered<SecuritySignals>()) {
      return const SizedBox.shrink();
    }

    final ThemeData theme = Theme.of(context);
    final SecuritySignals securitySignals = kGetIt<SecuritySignals>();

    return SignalBuilder(
      builder: (_) {
        final UserTrustScoreViewModel? trustVm = securitySignals.myTrustScore.value;
        final int level = trustVm?.trustLevel ?? 5;
        final bool isRestricted = trustVm?.isRestrictedNow ?? false;
        final bool isLow = trustVm?.isLowTrust ?? false;
        final Color accentColor = (isRestricted || isLow) ? theme.colorScheme.error : theme.colorScheme.primary;
        final String title = trustVm?.fullLevelTitle ?? 'Niveau 5 / 5 · Confiant';
        final String explanation = trustVm?.statusExplanation ?? 'Votre compte bénéficie du niveau de confiance maximal.';
        final String? lastReason = trustVm?.lastReason;

        return Container(
          width: .infinity,
          padding: .all(AppSpacing.spaceMd.value),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
            borderRadius: .circular(AppRadius.defaultValue.value),
            border: .all(
              color: accentColor.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: .start,
            spacing: AppSpacing.spaceSm.value,
            children: <Widget>[
              Row(
                spacing: AppSpacing.spaceSm.value,
                children: <Widget>[
                  Icon(
                    isRestricted ? Icons.gpp_bad_outlined : (isLow ? Icons.shield_outlined : Icons.verified_user_rounded),
                    color: accentColor,
                    size: 22,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: .start,
                      children: <Widget>[
                        Text(
                          'Indice de confiance',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: .bold,
                            color: accentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Row(
                spacing: AppSpacing.spaceXs.value,
                children: List<Widget>.generate(5, (int index) {
                  final bool isFilled = index < level;
                  return Expanded(
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: isFilled ? accentColor : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                        borderRadius: .circular(AppRadius.xs.value),
                      ),
                    ),
                  );
                }),
              ),
              Text(
                explanation,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (level < 5 && lastReason != null && lastReason.trim().isNotEmpty)
                Text(
                  'Dernier motif : $lastReason',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: accentColor,
                    fontStyle: .italic,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
