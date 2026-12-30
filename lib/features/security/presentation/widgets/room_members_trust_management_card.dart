import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/signals/security_signals.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/view_models/room_member_trust_view_model.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/widgets/room_member_trust_tile.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';
import 'package:signals_flutter/signals_flutter.dart';

class RoomMembersTrustManagementCard extends StatefulWidget {
  const new({required this.roomId, super.key});

  final String roomId;

  @override
  State<RoomMembersTrustManagementCard> createState() => _RoomMembersTrustManagementCardState();
}

class _RoomMembersTrustManagementCardState extends State<RoomMembersTrustManagementCard> {
  @override
  void initState() {
    super.initState();
    if (kGetIt.isRegistered<SecuritySignals>()) {
      unawaited(kGetIt<SecuritySignals>().fetchRoomMembersTrustScores(roomId: widget.roomId));
    }
  }

  Future<void> _handleChangeLevel(
    BuildContext context,
    RoomMemberTrustViewModel member,
    int newLevel,
  ) async {
    if (!kGetIt.isRegistered<SecuritySignals>()) {
      return;
    }

    final SecuritySignals securitySignals = kGetIt<SecuritySignals>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    final bool ok = await securitySignals.updateRoomMemberTrustLevel(
      roomId: widget.roomId,
      targetUserId: member.userId,
      trustLevel: newLevel,
    );

    if (!mounted) {
      return;
    }

    final String feedback = ok
        ? (newLevel == 1
              ? '${member.username} passé au Niveau 1 (envois suspendus pendant 24h).'
              : 'Niveau de confiance de ${member.username} ajusté à Lvl $newLevel / 5.')
        : (securitySignals.errorMessage.value ?? 'Impossible de modifier le niveau de confiance.');

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(feedback),
          behavior: .floating,
        ),
      );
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
        final List<RoomMemberTrustViewModel> members = securitySignals.roomMembersTrust.value;
        final bool isLoading = securitySignals.isLoadingMembersTrust.value;
        final String? updatingId = securitySignals.updatingTrustMemberId.value;

        return Container(
          width: .infinity,
          padding: .all(AppSpacing.spaceMd.value),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
            borderRadius: .circular(AppRadius.defaultValue.value),
            border: .all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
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
                    Icons.admin_panel_settings_outlined,
                    color: theme.colorScheme.primary,
                    size: 22,
                  ),
                  Expanded(
                    child: Text(
                      'Indice de confiance des membres',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: .bold),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Actualiser',
                    visualDensity: .compact,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    onPressed: isLoading
                        ? null
                        : () => unawaited(
                            securitySignals.fetchRoomMembersTrustScores(roomId: widget.roomId),
                          ),
                  ),
                ],
              ),
              Text(
                'Zone propriétaire : ajustez le niveau de confiance des membres du salon '
                '(Lvl 5 = Confiant · Lvl 2 = Avertissement · Lvl 1 = Suspension 24h).',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (isLoading && members.isEmpty)
                Padding(
                  padding: .symmetric(vertical: AppSpacing.spaceMd.value),
                  child: const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              else if (members.isEmpty)
                Text(
                  'Aucun membre trouvé dans ce salon.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.outline,
                    fontStyle: .italic,
                  ),
                )
              else
                Column(
                  spacing: AppSpacing.spaceSm.value,
                  children: members
                      .map(
                        (RoomMemberTrustViewModel member) => RoomMemberTrustTile(
                          key: ValueKey<String>('trust_member_${member.userId}'),
                          member: member,
                          isUpdating: updatingId == member.userId,
                          onSelectLevel: (int level) => _handleChangeLevel(context, member, level),
                        ),
                      )
                      .toList(),
                ),
            ],
          ),
        );
      },
    );
  }
}
