import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/signals/chat_signals.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';

class ChatDeleteMessageDialog extends StatelessWidget {
  const new({required this.message, super.key});

  final MessageViewModel message;

  static Future<void> show(BuildContext context, {required MessageViewModel message}) async {
    await showDialog<void>(
      context: context,
      builder: (_) => ChatDeleteMessageDialog(message: message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ChatSignals signals = kGetIt<ChatSignals>();

    return AlertDialog(
      title: const Text('Supprimer ce message ?'),
      content: const Text(
        'Ce message sera remplacé par « Message supprimé par son propriétaire » '
        'pour les membres qui l’ont déjà reçu.',
      ),
      actions: <Widget>[
        TextButton(onPressed: Navigator.of(context).pop, child: const Text('Annuler')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: theme.colorScheme.error, foregroundColor: theme.colorScheme.onError),
          onPressed: () async {
            Navigator.of(context).pop();
            await signals.deleteMessage(message);
          },
          child: const Text('Supprimer'),
        ),
      ],
    );
  }
}
