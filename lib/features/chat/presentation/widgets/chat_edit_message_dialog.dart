import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/signals/chat_signals.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';

class ChatEditMessageDialog extends StatefulWidget {
  const new({required this.message, super.key});

  final MessageViewModel message;

  static Future<void> show(BuildContext context, {required MessageViewModel message}) async {
    await showDialog<void>(
      context: context,
      builder: (_) => ChatEditMessageDialog(message: message),
    );
  }

  @override
  State<ChatEditMessageDialog> createState() => _ChatEditMessageDialogState();
}

class _ChatEditMessageDialogState extends State<ChatEditMessageDialog> {
  late final TextEditingController _controller;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.message.content);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final String trimmed = _controller.text.trim();
    if (trimmed.isEmpty || trimmed == widget.message.content || _isSaving) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool ok = await kGetIt<ChatSignals>().editMessage(message: widget.message, newPlainText: trimmed);

    if (mounted) {
      navigator.pop();
    }

    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Impossible de modifier ce message'), behavior: .floating),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Modifier le message'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 1,
        maxLines: 5,
        textCapitalization: .sentences,
        decoration: const InputDecoration(hintText: 'Votre message...', border: OutlineInputBorder()),
        onChanged: (_) => setState(() {}),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _isSaving ? null : Navigator.of(context).pop,
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: (_isSaving || _controller.text.trim().isEmpty || _controller.text.trim() == widget.message.content) ? null : _handleSave,
          child: _isSaving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Enregistrer'),
        ),
      ],
    );
  }
}
