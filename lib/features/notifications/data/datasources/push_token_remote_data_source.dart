import 'package:rose_gold_app_messenger/features/notifications/domain/entities/notification_status.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class PushTokenRemoteDataSource {
  String? get currentAuthenticatedUserId;

  Future<void> upsertPushToken({
    required String userId,
    required String token,
    required String platform,
    required NotificationStatus status,
  });

  Future<void> updateNotificationStatus({
    required String userId,
    required NotificationStatus status,
    String? token,
  });

  Future<void> deletePushToken({required String token});
}

class PushTokenRemoteDataSourceImpl implements PushTokenRemoteDataSource {
  new({required this.client});

  final SupabaseClient client;

  @override
  String? get currentAuthenticatedUserId => client.auth.currentUser?.id;

  @override
  Future<void> upsertPushToken({
    required String userId,
    required String token,
    required String platform,
    required NotificationStatus status,
  }) async {
    await client.from('user_push_tokens').upsert(
      <String, dynamic>{
        'user_id': userId,
        'token': token,
        'platform': platform,
        'notification_status': status.dbValue,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      onConflict: 'token',
    );
  }

  @override
  Future<void> updateNotificationStatus({
    required String userId,
    required NotificationStatus status,
    String? token,
  }) async {
    final Map<String, dynamic> payload = <String, dynamic>{
      'notification_status': status.dbValue,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    if (token != null && token.isNotEmpty) {
      await client.from('user_push_tokens').update(payload).eq('user_id', userId).eq('token', token);
    } else {
      await client.from('user_push_tokens').update(payload).eq('user_id', userId);
    }
  }

  @override
  Future<void> deletePushToken({required String token}) async {
    await client.from('user_push_tokens').delete().eq('token', token);
  }
}
