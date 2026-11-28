import 'package:material_ui/material_ui.dart';

class ChatClearRoomDialog extends StatelessWidget {
  const new({super.key});

  static Future<bool> show(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => const ChatClearRoomDialog(),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return AlertDialog(
      title: Row(
        spacing: 8,
        children: <Widget>[
          Icon(Icons.delete_sweep_outlined, color: theme.colorScheme.error),
          const Expanded(child: Text('Effacer la conversation ?')),
        ],
      ),
      content: const Text(
        'Tous les messages de ce salon seront supprimés sur votre appareil uniquement. '
        'Les autres participants conserveront leur historique.',
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Tout effacer'),
        ),
      ],
    );
  }
}
