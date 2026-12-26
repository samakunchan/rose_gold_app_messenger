import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/rooms/presentation/view_models/room_invitation_view_model.dart';
import 'package:rose_gold_app_messenger/themes/extensions/rooms_theme_extension.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';

enum InvitationNotificationAction {
  accept,
  decline,
  viewInvitation,
}

class InvitationNotificationSheet extends StatelessWidget {
  const new({required this.invitation, super.key});

  final RoomInvitationViewModel invitation;

  static Future<InvitationNotificationAction?> show({
    required BuildContext context,
    required RoomInvitationViewModel invitation,
  }) {
    FocusScope.of(context).unfocus();
    unawaited(HapticFeedback.lightImpact());

    return showModalBottomSheet<InvitationNotificationAction>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return InvitationNotificationSheet(invitation: invitation);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final FrontThemeExtension frontTheme = theme.extension<FrontThemeExtension>() ?? .light;
    final RoomsThemeExtension roomsTheme = theme.extension<RoomsThemeExtension>() ?? .light;

    return Container(
      padding: .symmetric(horizontal: AppSpacing.spaceLg.value, vertical: AppSpacing.spaceBase.value),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const .vertical(top: .circular(28)),
        boxShadow: <BoxShadow>[
          BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 20, offset: const Offset(0, -5)),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: .min,
          spacing: AppSpacing.spaceBase.value,
          children: <Widget>[
            // Barre de drag supérieure
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                borderRadius: .circular(2),
              ),
            ),

            const SizedBox(height: 4),

            // Icône d'invitation stylisée Rose Gold (même gabarit que showErrorSheet)
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
                shape: .circle,
              ),
              child: Icon(Icons.mail_outline_rounded, color: theme.colorScheme.primary, size: 28),
            ),

            // Titre de la notification
            Text(
              'Nouvelle invitation',
              textAlign: .center,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: .bold, letterSpacing: 0.5),
            ),

            // Message explicatif
            Text(
              '${invitation.inviterDisplayName} vous invite à rejoindre le salon « ${invitation.roomName} ».',
              textAlign: .center,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.4),
            ),

            const SizedBox(height: 8),

            // Action secondaire : rediriger vers la page d'accueil
            TextButton(
              onPressed: () => Navigator.of(context).pop(InvitationNotificationAction.viewInvitation),
              child: const Text('Voir l’invitation'),
            ),

            // Actions principales : Refuser / Accepter
            Row(
              spacing: AppSpacing.spaceSm.value,
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    style: roomsTheme.primaryOutlinedDecorationButton,
                    onPressed: () => Navigator.of(context).pop(InvitationNotificationAction.decline),
                    child: const Text('Refuser'),
                  ),
                ),
                Expanded(
                  child: ElevatedButton(
                    style: frontTheme.elevatedButtonStyle,
                    onPressed: () => Navigator.of(context).pop(InvitationNotificationAction.accept),
                    child: const Text('Accepter'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
