import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/rooms/presentation/widgets/monogram_user.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/view_models/room_member_trust_view_model.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';

class RoomMemberTrustTile extends StatelessWidget {
  const new({
    required this.member,
    required this.isUpdating,
    required this.onSelectLevel,
    super.key,
  });

  final RoomMemberTrustViewModel member;
  final bool isUpdating;
  final ValueChanged<int> onSelectLevel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int currentLevel = member.trustLevel;
    final bool isLow = currentLevel <= 2;
    final Color activeColor = isLow ? theme.colorScheme.error : theme.colorScheme.primary;
    final Color onActiveColor = isLow ? theme.colorScheme.onError : theme.colorScheme.onPrimary;

    return Container(
      padding: .all(AppSpacing.spaceSm.value),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.7),
        borderRadius: .circular(AppRadius.md.value),
        border: .all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        spacing: AppSpacing.spaceSm.value,
        children: <Widget>[
          Row(
            spacing: AppSpacing.spaceSm.value,
            children: <Widget>[
              MonogramUser(
                username: member.username,
                avatarUrl: member.avatarUrl,
                size: 36,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: <Widget>[
                    Text(
                      member.username,
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: .bold),
                    ),
                    if (member.displaySubtitle.isNotEmpty)
                      Text(
                        member.displaySubtitle,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (isUpdating)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Text(
                  member.levelLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: activeColor,
                    fontWeight: .bold,
                  ),
                ),
            ],
          ),
          Row(
            spacing: AppSpacing.spaceXs.value,
            children: List<Widget>.generate(5, (int index) {
              final int levelOption = index + 1;
              final bool isSelected = levelOption == currentLevel;
              final bool isDangerLevel = levelOption <= 2;
              final Color optionAccent = isDangerLevel ? theme.colorScheme.error : theme.colorScheme.primary;
              final Color optionOnAccent = isDangerLevel ? theme.colorScheme.onError : theme.colorScheme.onPrimary;

              return Expanded(
                child: InkWell(
                  borderRadius: .circular(AppRadius.sm.value),
                  onTap: (isUpdating || isSelected) ? null : () => onSelectLevel(levelOption),
                  child: Container(
                    padding: .symmetric(vertical: AppSpacing.spaceXs.value),
                    alignment: .center,
                    decoration: BoxDecoration(
                      color: isSelected ? (levelOption == currentLevel ? activeColor : optionAccent) : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                      borderRadius: .circular(AppRadius.sm.value),
                      border: .all(
                        color: isSelected ? optionAccent : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      'Lvl $levelOption',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: isSelected ? .bold : .w500,
                        color: isSelected ? (levelOption == currentLevel ? onActiveColor : optionOnAccent) : theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
