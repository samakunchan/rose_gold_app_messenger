import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';

class ChatDateSeparator extends StatelessWidget {
  const new({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: .symmetric(vertical: AppSpacing.spaceSm.value, horizontal: AppSpacing.spaceMd.value),
      child: Center(
        child: Container(
          padding: .symmetric(horizontal: AppSpacing.spaceMd.value, vertical: AppSpacing.spaceXs.value),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.8),
            borderRadius: .circular(AppRadius.full.value),
            border: .all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4)),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontWeight: .w600),
          ),
        ),
      ),
    );
  }
}
