import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/media_gallery/chat_media_gallery_empty_view.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/media_gallery/chat_media_gallery_tile.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';

class ChatMediaGalleryGrid extends StatelessWidget {
  const new({
    required this.items,
    required this.emptyMessage,
    required this.isSelectionMode,
    required this.selectedIds,
    required this.onToggleItem,
    required this.onEnterSelectionWithItem,
    super.key,
  });

  final List<MessageViewModel> items;
  final String emptyMessage;
  final bool isSelectionMode;
  final Set<String> selectedIds;
  final ValueChanged<String> onToggleItem;
  final ValueChanged<String> onEnterSelectionWithItem;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return ChatMediaGalleryEmptyView(message: emptyMessage);
    }

    return GridView.builder(
      padding: .all(AppSpacing.spaceMd.value),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 170,
        mainAxisSpacing: AppSpacing.spaceSm.value,
        crossAxisSpacing: AppSpacing.spaceSm.value,
      ),
      itemCount: items.length,
      itemBuilder: (BuildContext context, int index) {
        final MessageViewModel item = items[index];
        return ChatMediaGalleryTile(
          key: ValueKey<String>(item.id),
          message: item,
          isSelectionMode: isSelectionMode,
          isSelected: selectedIds.contains(item.id),
          onToggleSelection: () => onToggleItem(item.id),
          onEnterSelection: () => onEnterSelectionWithItem(item.id),
        );
      },
    );
  }
}
