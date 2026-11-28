import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';

class ChatMediaGalleryEmptyView extends StatelessWidget {
  const new({
    required this.message,
    super.key,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: .all(AppSpacing.spaceXl.value),
        child: Column(
          mainAxisSize: .min,
          spacing: AppSpacing.spaceMd.value,
          children: <Widget>[
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.12),
                shape: .circle,
              ),
              child: Icon(
                Icons.photo_library_outlined,
                size: 32,
                color: theme.colorScheme.primary,
              ),
            ),
            Text(
              message,
              textAlign: .center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
