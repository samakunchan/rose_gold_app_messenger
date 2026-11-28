import 'package:dart_either/dart_either.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/media/domain/usecases/save_image_to_gallery_use_case.dart';

class ChatSaveImageButton extends StatefulWidget {
  const new({required this.imageBytes, this.fileName, super.key});

  final Uint8List imageBytes;
  final String? fileName;

  @override
  State<ChatSaveImageButton> createState() => _ChatSaveImageButtonState();
}

class _ChatSaveImageButtonState extends State<ChatSaveImageButton> {
  bool _isSaving = false;

  Future<void> _handleSave() async {
    if (_isSaving) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final SaveImageToGalleryUseCase saveUseCase = kGetIt<SaveImageToGalleryUseCase>();
    final Either<Failure, void> result = await saveUseCase(bytes: widget.imageBytes, fileName: widget.fileName);

    if (mounted) {
      setState(() {
        _isSaving = false;
      });
    }

    result.fold(
      ifLeft: (Failure failure) {
        messenger.showSnackBar(
          SnackBar(content: Text(failure.message), behavior: .floating),
        );
      },
      ifRight: (_) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Image enregistrée dans votre photothèque'), behavior: .floating),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Enregistrer dans la photothèque',
      child: Material(
        color: Colors.black.withValues(alpha: 0.55),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _isSaving ? null : _handleSave,
          child: Padding(
            padding: const .all(6),
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.download_rounded, size: 18, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
