import 'package:dart_either/dart_either.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/entities/encrypted_media_attachment.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/signals/chat_signals.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/media_gallery/chat_delete_multiple_media_dialog.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/media_gallery/chat_media_gallery_action_bar.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/media_gallery/chat_media_gallery_grid.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/save_image_to_gallery_use_case.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/save_video_to_gallery_use_case.dart';
import 'package:signals_flutter/signals_flutter.dart';

class ChatRoomMediaGalleryScreen extends StatefulWidget {
  const new({
    required this.roomId,
    required this.roomName,
    super.key,
  });

  final String roomId;
  final String roomName;

  @override
  State<ChatRoomMediaGalleryScreen> createState() => _ChatRoomMediaGalleryScreenState();
}

class _ChatRoomMediaGalleryScreenState extends State<ChatRoomMediaGalleryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final ChatSignals _chatSignals;

  final Set<String> _selectedIds = <String>{};
  bool _isSelectionMode = false;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _chatSignals = kGetIt<ChatSignals>();
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_onTabChanged)
      ..dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedIds.clear();
      }
    });
  }

  void _enterSelectionWithItem(String messageId) {
    setState(() {
      _isSelectionMode = true;
      _selectedIds.add(messageId);
    });
  }

  void _toggleItem(String messageId) {
    setState(() {
      if (_selectedIds.contains(messageId)) {
        _selectedIds.remove(messageId);
      } else {
        _selectedIds.add(messageId);
      }
    });
  }

  void _toggleSelectAllForTab(List<MessageViewModel> currentTabItems) {
    final Set<String> tabIds = currentTabItems.map((MessageViewModel m) => m.id).toSet();
    final bool allTabSelected = tabIds.isNotEmpty && tabIds.every(_selectedIds.contains);

    setState(() {
      if (allTabSelected) {
        _selectedIds.removeAll(tabIds);
      } else {
        _selectedIds.addAll(tabIds);
      }
    });
  }

  Future<void> _handleDownloadSelected(List<MessageViewModel> selectedMessages) async {
    if (_isBusy || selectedMessages.isEmpty) {
      return;
    }

    setState(() {
      _isBusy = true;
    });

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final SaveImageToGalleryUseCase saveImageUseCase = kGetIt<SaveImageToGalleryUseCase>();
    final SaveVideoToGalleryUseCase saveVideoUseCase = kGetIt<SaveVideoToGalleryUseCase>();

    int savedCount = 0;
    String? lastFailureMessage;

    for (final MessageViewModel message in selectedMessages) {
      final EncryptedMediaAttachment? attachment = message.attachment;
      if (attachment == null || message.isMediaDeleted) {
        continue;
      }

      final Uint8List? bytes = await _chatSignals.getOrDownloadMedia(
        attachment,
        messageId: message.id,
      );
      if (bytes == null) {
        lastFailureMessage = 'Certains médias ne sont plus disponibles.';
        continue;
      }

      final Either<Failure, void> saveResult = message.isVideo
          ? await saveVideoUseCase(bytes: bytes, fileName: attachment.fileName)
          : await saveImageUseCase(bytes: bytes, fileName: attachment.fileName);

      if (saveResult.isRight) {
        savedCount++;
      } else {
        saveResult.fold(
          ifLeft: (Failure failure) {
            lastFailureMessage = failure.message;
          },
          ifRight: (_) {},
        );
      }
    }

    if (mounted) {
      setState(() {
        _isBusy = false;
        _isSelectionMode = false;
        _selectedIds.clear();
      });
    }

    if (savedCount == selectedMessages.length) {
      final String label = savedCount > 1
          ? '$savedCount médias enregistrés dans votre photothèque'
          : 'Média enregistré dans votre photothèque';
      messenger.showSnackBar(
        SnackBar(content: Text(label), behavior: .floating),
      );
    } else if (savedCount > 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '$savedCount/${selectedMessages.length} enregistrés. ${lastFailureMessage ?? ''}',
          ),
          behavior: .floating,
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(lastFailureMessage ?? 'Impossible d’enregistrer la sélection.'),
          behavior: .floating,
        ),
      );
    }
  }

  Future<void> _handleDeleteSelected(List<MessageViewModel> selectedMessages) async {
    if (_isBusy || selectedMessages.isEmpty) {
      return;
    }

    final bool allOwnedByMe = selectedMessages.every((MessageViewModel m) => m.isMe);
    if (!allOwnedByMe) {
      return;
    }

    final bool confirmed = await ChatDeleteMultipleMediaDialog.show(
      context,
      count: selectedMessages.length,
    );
    if (!confirmed || !mounted) {
      return;
    }

    setState(() {
      _isBusy = true;
    });

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    int deletedCount = 0;

    for (final MessageViewModel message in selectedMessages) {
      final bool ok = await _chatSignals.deleteMessageMedia(message);
      if (ok) {
        deletedCount++;
      }
    }

    if (mounted) {
      setState(() {
        _isBusy = false;
        _isSelectionMode = false;
        _selectedIds.clear();
      });
    }

    final String feedback = deletedCount > 1
        ? '$deletedCount médias supprimés du salon'
        : 'Média supprimé du salon';
    messenger.showSnackBar(
      SnackBar(content: Text(feedback), behavior: .floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return SignalBuilder(
      builder: (_) {
        final List<MessageViewModel> allRoomMessages = _chatSignals.messages.value;

        // Du plus récent au plus ancien pour une consultation galerie naturelle
        final List<MessageViewModel> allMedia = allRoomMessages
            .where((MessageViewModel m) => m.roomId == widget.roomId && m.hasMedia && !m.isMediaDeleted)
            .toList()
            .reversed
            .toList();

        final List<MessageViewModel> myMedia = allMedia
            .where((MessageViewModel m) => m.isMe)
            .toList();

        // Garde uniquement les sélections encore actives (si un pair supprime en direct)
        final List<MessageViewModel> selectedMessages = allMedia
            .where((MessageViewModel m) => _selectedIds.contains(m.id))
            .toList();
        final Set<String> activeSelectedIds = selectedMessages.map((MessageViewModel m) => m.id).toSet();

        final List<MessageViewModel> currentTabItems = _tabController.index == 0 ? allMedia : myMedia;
        final bool allCurrentTabSelected = currentTabItems.isNotEmpty &&
            currentTabItems.every((MessageViewModel m) => activeSelectedIds.contains(m.id));

        final String appBarTitle = _isSelectionMode
            ? (activeSelectedIds.isEmpty
                  ? 'Sélectionner des médias'
                  : '${activeSelectedIds.length} sélectionné${activeSelectedIds.length > 1 ? 's' : ''}')
            : 'Médias · ${widget.roomName}';

        return Scaffold(
          appBar: AppBar(
            title: Text(
              appBarTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: .bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            actions: <Widget>[
              if (_isSelectionMode && currentTabItems.isNotEmpty)
                TextButton(
                  onPressed: _isBusy ? null : () => _toggleSelectAllForTab(currentTabItems),
                  child: Text(allCurrentTabSelected ? 'Tout désélectionner' : 'Tout'),
                ),
              if (allMedia.isNotEmpty || _isSelectionMode)
                TextButton(
                  onPressed: _isBusy ? null : _toggleSelectionMode,
                  child: Text(_isSelectionMode ? 'Annuler' : 'Sélectionner'),
                ),
            ],
            bottom: TabBar(
              controller: _tabController,
              tabs: <Widget>[
                Tab(text: 'Tous les médias (${allMedia.length})'),
                Tab(text: 'Mes médias (${myMedia.length})'),
              ],
            ),
          ),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: <Widget>[
                      ChatMediaGalleryGrid(
                        items: allMedia,
                        emptyMessage: 'Aucun média partagé dans ce salon pour le moment.',
                        isSelectionMode: _isSelectionMode,
                        selectedIds: activeSelectedIds,
                        onToggleItem: _toggleItem,
                        onEnterSelectionWithItem: _enterSelectionWithItem,
                      ),
                      ChatMediaGalleryGrid(
                        items: myMedia,
                        emptyMessage: 'Vous n’avez encore partagé aucun média dans ce salon.',
                        isSelectionMode: _isSelectionMode,
                        selectedIds: activeSelectedIds,
                        onToggleItem: _toggleItem,
                        onEnterSelectionWithItem: _enterSelectionWithItem,
                      ),
                    ],
                  ),
                ),
                if (_isSelectionMode)
                  ChatMediaGalleryActionBar(
                    selectedMessages: selectedMessages,
                    isBusy: _isBusy,
                    onDownloadSelected: () => _handleDownloadSelected(selectedMessages),
                    onDeleteSelected: () => _handleDeleteSelected(selectedMessages),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
