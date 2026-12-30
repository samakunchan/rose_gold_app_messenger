import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/screens/chat_room_media_gallery_screen.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/signals/chat_signals.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_clear_room_dialog.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_search_delegate.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/e2ee_passphrase_bottom_sheet.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/signals/security_signals.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/view_models/room_security_bot_view_model.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';
import 'package:signals_flutter/signals_flutter.dart';

enum _ChatAppBarAction {
  search,
  mediaGallery,
  security,
  clearChat,
}

class ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  const new({required this.roomId, required this.roomName, super.key});

  final String roomId;
  final String roomName;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  void _showSecurityDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Row(
          children: <Widget>[
            Icon(Icons.verified_user_outlined),
            SizedBox(width: 8),
            Text('Sécurité du salon'),
          ],
        ),
        content: const Text(
          'Ce salon utilise un protocole Zero-Knowledge basé sur X25519 (Curve25519) et ChaCha20-Poly1305. '
          'Les clés privées ne quittent jamais votre appareil et le serveur Supabase ne stocke que des données illisibles.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Fermer'),
          ),
          FilledButton.tonalIcon(
            icon: const Icon(Icons.vpn_key_rounded, size: 16),
            label: const Text('Ma phrase secrète'),
            onPressed: () {
              Navigator.of(ctx).pop();
              unawaited(E2eePassphraseBottomSheet.show(context));
            },
          ),
        ],
      ),
    );
  }

  void _handleAction(BuildContext context, _ChatAppBarAction action) {
    switch (action) {
      case _ChatAppBarAction.search:
        unawaited(
          showSearch<void>(
            context: context,
            delegate: ChatSearchDelegate(roomId: roomId),
          ),
        );
      case _ChatAppBarAction.mediaGallery:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ChatRoomMediaGalleryScreen(
              roomId: roomId,
              roomName: roomName,
            ),
          ),
        );
      case _ChatAppBarAction.security:
        _showSecurityDialog(context);
      case _ChatAppBarAction.clearChat:
        unawaited(_handleClearChat(context));
    }
  }

  Future<void> _handleClearChat(BuildContext context) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool confirmed = await ChatClearRoomDialog.show(context);
    if (!confirmed) {
      return;
    }

    final bool ok = await kGetIt<ChatSignals>().clearCurrentRoomHistory(roomId: roomId);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Historique du salon effacé sur cet appareil' : 'Impossible d’effacer l’historique du salon',
        ),
        behavior: .floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return AppBar(
      title: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: <Widget>[
          Text(
            roomName,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: .bold, color: theme.colorScheme.onSurface),
          ),
          Row(
            mainAxisSize: .min,
            spacing: 4,
            children: <Widget>[
              Icon(Icons.lock_rounded, size: 12, color: theme.colorScheme.primary),
              Text(
                'Chiffrement de bout en bout',
                style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.primary, fontSize: 10),
              ),
            ],
          ),
        ],
      ),
      actions: <Widget>[
        if (kGetIt.isRegistered<SecuritySignals>())
          SignalBuilder(
            builder: (_) {
              final RoomSecurityBotViewModel? botVm = kGetIt<SecuritySignals>().currentRoomBot.value;
              if (botVm == null || !botVm.isEnabled) {
                return const SizedBox.shrink();
              }

              return IconButton(
                tooltip: botVm.appBarTooltip,
                icon: Icon(
                  Icons.smart_toy_outlined,
                  color: theme.colorScheme.primary,
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text('Bot de sécurité actif sur ce salon.'),
                        behavior: .floating,
                      ),
                    );
                },
              );
            },
          ),
        PopupMenuButton<_ChatAppBarAction>(
          tooltip: 'Options du salon',
          icon: const Icon(Icons.more_vert_rounded),
          shape: RoundedRectangleBorder(
            borderRadius: .circular(AppRadius.card.value),
          ),
          onSelected: (_ChatAppBarAction action) => _handleAction(context, action),
          itemBuilder: (BuildContext context) => <PopupMenuEntry<_ChatAppBarAction>>[
            const PopupMenuItem<_ChatAppBarAction>(
              value: _ChatAppBarAction.search,
              child: Row(
                spacing: 12,
                children: <Widget>[
                  Icon(Icons.search_rounded, size: 20),
                  Text('Rechercher'),
                ],
              ),
            ),
            const PopupMenuItem<_ChatAppBarAction>(
              value: _ChatAppBarAction.mediaGallery,
              child: Row(
                spacing: 12,
                children: <Widget>[
                  Icon(Icons.photo_library_outlined, size: 20),
                  Text('Médias du salon'),
                ],
              ),
            ),
            const PopupMenuItem<_ChatAppBarAction>(
              value: _ChatAppBarAction.security,
              child: Row(
                spacing: 12,
                children: <Widget>[
                  Icon(Icons.shield_outlined, size: 20),
                  Text('Sécurité E2EE'),
                ],
              ),
            ),
            const PopupMenuDivider(),
            PopupMenuItem<_ChatAppBarAction>(
              value: _ChatAppBarAction.clearChat,
              child: Row(
                spacing: 12,
                children: <Widget>[
                  Icon(Icons.delete_sweep_outlined, size: 20, color: theme.colorScheme.error),
                  Text(
                    'Effacer le chat',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                      fontWeight: .w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
