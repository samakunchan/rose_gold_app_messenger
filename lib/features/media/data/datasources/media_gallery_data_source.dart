import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';

abstract class MediaGalleryDataSource {
  Future<void> saveImageToGallery({required Uint8List bytes, String? fileName});
  Future<void> saveVideoToGallery({required Uint8List bytes, String? fileName});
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

  String _extractVideoExtension(String? rawFileName) {
    if (rawFileName != null && rawFileName.contains('.')) {
      final String ext = rawFileName.split('.').last.trim().toLowerCase();
      if (ext.isNotEmpty && ext.length <= 5) {
        return ext;
      }
    }
    return 'mp4';
  }

  @override
  Future<void> saveImageToGallery({required Uint8List bytes, String? fileName}) async {
    final String baseName = _sanitizeBaseName(fileName);
    await Gal.putImageBytes(bytes, name: baseName);
  }

  @override
  Future<void> saveVideoToGallery({required Uint8List bytes, String? fileName}) async {
    final String baseName = _sanitizeBaseName(fileName);
    final String ext = _extractVideoExtension(fileName);
    final int timestamp = DateTime.now().millisecondsSinceEpoch;
    final File tempFile = File('${Directory.systemTemp.path}/rose_gold_${timestamp}_$baseName.$ext');
    try {
      await tempFile.writeAsBytes(bytes, flush: true);
      await Gal.putVideo(tempFile.path);
    } finally {
      if (tempFile.existsSync()) {
        await tempFile.delete();
      }
    }
  }
}
