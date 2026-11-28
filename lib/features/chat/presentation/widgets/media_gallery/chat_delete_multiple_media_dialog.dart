import 'package:material_ui/material_ui.dart';

class ChatDeleteMultipleMediaDialog extends StatelessWidget {
  const new({required this.count, super.key});

  final int count;

  static Future<bool> show(BuildContext context, {required int count}) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => ChatDeleteMultipleMediaDialog(count: count),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String titleText = count > 1 ? 'Supprimer ces $count médias ?' : 'Supprimer ce média ?';
    final String bodyText = count > 1
        ? 'Ces $count médias seront définitivement supprimés pour tous les participants du salon et remplacés par « Média supprimé par son propriétaire ».'
        : 'Ce média sera définitivement supprimé pour tous les participants du salon et remplacé par « Média supprimé par son propriétaire ».';

    return AlertDialog(
      title: Text(titleText),
      content: Text(bodyText),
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
          child: const Text('Supprimer'),
        ),
      ],
    );
  }
}
