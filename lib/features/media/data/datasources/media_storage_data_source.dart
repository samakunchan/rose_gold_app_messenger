import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class MediaStorageDataSource {
  Future<String> uploadPublicAvatar({required Uint8List bytes, required String fileExtension, String? mimeType, String? customPrefix});
  Future<void> deletePublicAvatar({String? customPrefix});
}

class MediaStorageDataSourceImpl extends MediaStorageDataSource {
  new({required this.client});

  final SupabaseClient client;

  @override
  Future<String> uploadPublicAvatar({required Uint8List bytes, required String fileExtension, String? mimeType, String? customPrefix}) async {
    final String currentUserId = client.auth.currentUser!.id;
    final String ext = _normalizeExtension(fileExtension);
    final String fileName = buildAvatarFileName(fileExtension: ext, customPrefix: customPrefix);
    final String path = '$currentUserId/$fileName';
    final String resolvedContentType = _resolveMimeType(ext, mimeType);

    await client.storage.from('avatars').uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: resolvedContentType, upsert: true),
    );

    await _cleanupPreviousAvatars(userId: currentUserId, keepFileName: fileName, customPrefix: customPrefix);

    final String publicUrl = client.storage.from('avatars').getPublicUrl(path);
    final int cacheVersion = DateTime.now().millisecondsSinceEpoch;
    return '$publicUrl?v=$cacheVersion';
  }

  @override
  Future<void> deletePublicAvatar({String? customPrefix}) async {
    final String? currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      return;
    }

    await _cleanupPreviousAvatars(userId: currentUserId, keepFileName: null, customPrefix: customPrefix);
  }

  Future<void> _cleanupPreviousAvatars({required String userId, required String? keepFileName, String? customPrefix}) async {
    try {
      final List<FileObject> existingFiles = await client.storage.from('avatars').list(path: userId);
      final List<String> pathsToRemove = selectStaleAvatarPaths(
        userId: userId,
        existingFileNames: existingFiles.map((FileObject file) => file.name).toList(),
        keepFileName: keepFileName,
        customPrefix: customPrefix,
      );

      if (pathsToRemove.isNotEmpty) {
        await client.storage.from('avatars').remove(pathsToRemove);
      }
    } on Exception catch (e) {
      if (kDebugMode) {
        print('Erreur nettoyage anciens avatars: $e');
      }
    }
  }

  @visibleForTesting
  static String buildAvatarFileName({required String fileExtension, String? customPrefix}) {
    final String ext = _normalizeExtension(fileExtension);
    final String baseName = (customPrefix != null && customPrefix.isNotEmpty) ? customPrefix : 'avatar';
    return '$baseName.$ext';
  }

  @visibleForTesting
  static List<String> selectStaleAvatarPaths({
    required String userId,
    required List<String> existingFileNames,
    required String? keepFileName,
    String? customPrefix,
  }) {
    final bool isRoomAvatar = customPrefix != null && customPrefix.isNotEmpty;
    final List<String> stalePaths = <String>[];

    for (final String name in existingFileNames) {
      if (name.isEmpty || name == keepFileName) {
        continue;
      }

      if (isRoomAvatar) {
        if (name.startsWith('$customPrefix.') || name.startsWith('${customPrefix}_')) {
          stalePaths.add('$userId/$name');
        }
      } else {
        // Pour l'avatar de profil utilisateur, on nettoie tout sauf les avatars de salons (room_*)
        if (!name.startsWith('room_')) {
          stalePaths.add('$userId/$name');
        }
      }
    }

    return stalePaths;
  }

  static String _normalizeExtension(String fileExtension) {
    final String cleaned = fileExtension.replaceAll('.', '').trim().toLowerCase();
    return cleaned.isNotEmpty ? cleaned : 'jpg';
  }

  String _resolveMimeType(String ext, String? explicitMimeType) {
    final String? mime = explicitMimeType?.toLowerCase().trim();
    if (mime != null && mime.isNotEmpty) {
      if (mime == 'image/jpg') {
        return 'image/jpeg';
      }
      return mime;
    }
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }
}
