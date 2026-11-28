import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rose_gold_app_messenger/features/chat/data/datasources/chat_media_cache_data_source.dart';

void main() {
  late Directory tempDir;
  late ChatMediaCacheDataSource cacheDataSource;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('chat_media_cache_test_');
    cacheDataSource = ChatMediaCacheDataSourceImpl(overrideCacheDir: tempDir);
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('saveEncryptedMedia, readEncryptedMedia and deleteMedia manage local encrypted blobs', () async {
    const String storagePath = 'user_123/1700000000_999.jpg.enc';
    final Uint8List encryptedPayload = Uint8List.fromList(utf8.encode('encrypted-binary-blob'));

    expect(await cacheDataSource.readEncryptedMedia(storagePath: storagePath), isNull);

    await cacheDataSource.saveEncryptedMedia(storagePath: storagePath, encryptedBytes: encryptedPayload);

    final Uint8List? restored = await cacheDataSource.readEncryptedMedia(storagePath: storagePath);
    expect(restored, equals(encryptedPayload));

    await cacheDataSource.deleteMedia(storagePath: storagePath);
    expect(await cacheDataSource.readEncryptedMedia(storagePath: storagePath), isNull);
  });

  test('deleteMultipleMedia removes only targeted paths and clearAllCachedMedia purges everything', () async {
    final Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
    await cacheDataSource.saveEncryptedMedia(storagePath: 'u1/a.jpg.enc', encryptedBytes: bytes);
    await cacheDataSource.saveEncryptedMedia(storagePath: 'u1/b.jpg.enc', encryptedBytes: bytes);
    await cacheDataSource.saveEncryptedMedia(storagePath: 'u2/c.jpg.enc', encryptedBytes: bytes);

    await cacheDataSource.deleteMultipleMedia(storagePaths: <String>['u1/a.jpg.enc', 'u1/b.jpg.enc']);

    expect(await cacheDataSource.readEncryptedMedia(storagePath: 'u1/a.jpg.enc'), isNull);
    expect(await cacheDataSource.readEncryptedMedia(storagePath: 'u1/b.jpg.enc'), isNull);
    expect(await cacheDataSource.readEncryptedMedia(storagePath: 'u2/c.jpg.enc'), equals(bytes));

    final int purgedCount = await cacheDataSource.clearAllCachedMedia();
    expect(purgedCount, equals(1));
    expect(await cacheDataSource.readEncryptedMedia(storagePath: 'u2/c.jpg.enc'), isNull);
  });
}
