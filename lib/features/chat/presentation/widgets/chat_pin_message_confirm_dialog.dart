import 'package:material_ui/material_ui.dart';

class ChatPinMessageConfirmDialog extends StatelessWidget {
  const new({
    required this.hasExistingPin,
    super.key,
  });

  final bool hasExistingPin;

  static Future<bool> show(
    BuildContext context, {
    required bool hasExistingPin,
  }) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => ChatPinMessageConfirmDialog(hasExistingPin: hasExistingPin),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final String content = hasExistingPin
        ? 'Ce message remplacera le message actuellement épinglé et sera visible en haut du salon par tous les membres, y compris les futurs arrivants.'
        : 'Ce message sera affiché en haut du salon pour tous les membres, y compris les futurs arrivants.';

    return AlertDialog(
      title: const Text('Épingler ce message ?'),
      content: Text(content),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Épingler'),
        ),
      ],
    );
  }
}
