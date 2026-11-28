import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

abstract class ChatMediaCacheDataSource {
  Future<Uint8List?> readEncryptedMedia({required String storagePath});
  Future<void> saveEncryptedMedia({required String storagePath, required Uint8List encryptedBytes});
  Future<void> deleteMedia({required String storagePath});
  Future<void> deleteMultipleMedia({required Iterable<String> storagePaths});
  Future<int> clearAllCachedMedia();
}

class ChatMediaCacheDataSourceImpl extends ChatMediaCacheDataSource {
  new({this.overrideCacheDir});

  final Directory? overrideCacheDir;

  Future<Directory> _getCacheDirectory() async {
    if (overrideCacheDir != null) {
      if (!overrideCacheDir!.existsSync()) {
        await overrideCacheDir!.create(recursive: true);
      }
      return overrideCacheDir!;
    }

    final Directory supportDir = await getApplicationSupportDirectory();
    final Directory cacheDir = Directory('${supportDir.path}/chat_media_cache');
    if (!cacheDir.existsSync()) {
      await cacheDir.create(recursive: true);
    }
    return cacheDir;
  }

  String _safeFileName(String storagePath) {
    final String sanitized = storagePath.replaceAll(RegExp('[^a-zA-Z0-9._-]'), '_');
    return sanitized.endsWith('.enc') ? sanitized : '$sanitized.enc';
  }

  Future<File> _resolveFile(String storagePath) async {
    final Directory dir = await _getCacheDirectory();
    return File('${dir.path}/${_safeFileName(storagePath)}');
  }

  @override
  Future<Uint8List?> readEncryptedMedia({required String storagePath}) async {
    try {
      final File file = await _resolveFile(storagePath);
      if (!file.existsSync()) {
        return null;
      }
      return await file.readAsBytes();
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur readEncryptedMedia cache disque: $e');
      }
      return null;
    }
  }

  @override
  Future<void> saveEncryptedMedia({required String storagePath, required Uint8List encryptedBytes}) async {
    try {
      final File file = await _resolveFile(storagePath);
      await file.writeAsBytes(encryptedBytes, flush: true);
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur saveEncryptedMedia cache disque: $e');
      }
    }
  }

  @override
  Future<void> deleteMedia({required String storagePath}) async {
    try {
      final File file = await _resolveFile(storagePath);
      if (file.existsSync()) {
        await file.delete();
      }
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur deleteMedia cache disque: $e');
      }
    }
  }

  @override
  Future<void> deleteMultipleMedia({required Iterable<String> storagePaths}) async {
    for (final String path in storagePaths) {
      if (path.isNotEmpty) {
        await deleteMedia(storagePath: path);
      }
    }
  }

  @override
  Future<int> clearAllCachedMedia() async {
    int deletedCount = 0;
    try {
      final Directory dir = await _getCacheDirectory();
      if (!dir.existsSync()) {
        return 0;
      }
      final List<FileSystemEntity> entities = dir.listSync();
      for (final FileSystemEntity entity in entities) {
        if (entity is File) {
          await entity.delete();
          deletedCount++;
        }
      }
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur clearAllCachedMedia: $e');
      }
    }
    return deletedCount;
  }
}
