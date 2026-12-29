import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/signals/security_signals.dart';
import 'package:rose_gold_app_messenger/features/security/presentation/view_models/room_security_bot_view_model.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';
import 'package:signals_flutter/signals_flutter.dart';

class RoomSecurityBotSwitchCard extends StatefulWidget {
  const new({required this.roomId, super.key});

  final String roomId;

  @override
  State<RoomSecurityBotSwitchCard> createState() => _RoomSecurityBotSwitchCardState();
}

class _RoomSecurityBotSwitchCardState extends State<RoomSecurityBotSwitchCard> {
  @override
  void initState() {
    super.initState();
    if (kGetIt.isRegistered<SecuritySignals>()) {
      kGetIt<SecuritySignals>().subscribeToRoomSecurityBot(widget.roomId);
    }
  }

  Future<void> _handleToggle(BuildContext context, bool enabled) async {
    if (!kGetIt.isRegistered<SecuritySignals>()) {
      return;
    }

    final SecuritySignals securitySignals = kGetIt<SecuritySignals>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    final bool ok = await securitySignals.setRoomSecurityBotEnabled(
      roomId: widget.roomId,
      enabled: enabled,
    );

    if (!mounted) {
      return;
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (enabled ? 'Bot de sécurité activé sur ce salon.' : 'Bot de sécurité désactivé. Le salon repasse en E2EE strict.')
              : (securitySignals.errorMessage.value ?? 'Impossible de modifier le bot de sécurité.'),
        ),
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
        final RoomSecurityBotViewModel? botVm = securitySignals.currentRoomBot.value;
        final bool isUpdating = securitySignals.isBotUpdating.value;
        final bool isEnabled = botVm?.isEnabled ?? true;
        final String description =
            botVm?.settingsDescription ??
            'Analyse les messages en arrière-plan et se désactive automatiquement lorsque les échanges sont sains.';

        return Container(
          width: .infinity,
          padding: .all(AppSpacing.spaceMd.value),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
            borderRadius: .circular(AppRadius.defaultValue.value),
            border: .all(
              color: isEnabled ? theme.colorScheme.primary.withValues(alpha: 0.45) : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: .start,
            spacing: AppSpacing.spaceXs.value,
            children: <Widget>[
              Row(
                spacing: AppSpacing.spaceSm.value,
                children: <Widget>[
                  Icon(
                    isEnabled ? Icons.shield_rounded : Icons.lock_outline_rounded,
                    color: isEnabled ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                    size: 22,
                  ),
                  Expanded(
                    child: Text(
                      'Bot de sécurité (Llama Guard)',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: .bold),
                    ),
                  ),
                  Switch.adaptive(
                    value: isEnabled,
                    onChanged: isUpdating ? null : (bool value) => _handleToggle(context, value),
                  ),
                ],
              ),
              Text(
                description,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        );
      },
    );
  }
}
