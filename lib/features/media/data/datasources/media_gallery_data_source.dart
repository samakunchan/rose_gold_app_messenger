import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';

abstract class MediaGalleryDataSource {
  Future<void> saveImageToGallery({required Uint8List bytes, String? fileName});
}

class MediaGalleryDataSourceImpl extends MediaGalleryDataSource {
  new();

  String _sanitizeBaseName(String? rawFileName) {
    if (rawFileName == null || rawFileName.trim().isEmpty) {
      return 'rose_gold_${DateTime.now().millisecondsSinceEpoch}';
    }
    final String trimmed = rawFileName.trim();
    final int dotIndex = trimmed.lastIndexOf('.');
    final String withoutExt = dotIndex > 0 ? trimmed.substring(0, dotIndex) : trimmed;
    final String cleaned = withoutExt.replaceAll(RegExp(r'[^\w\-]'), '_');
    return cleaned.isNotEmpty ? cleaned : 'rose_gold_${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Future<void> saveImageToGallery({required Uint8List bytes, String? fileName}) async {
    final String baseName = _sanitizeBaseName(fileName);
    await Gal.putImageBytes(bytes, name: baseName);
  }
}
