import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/di/chat_d_i.dart';
import 'package:rose_gold_app_messenger/features/core/database/app_database.dart';
import 'package:rose_gold_app_messenger/features/feedback/di/feedback_d_i.dart';
import 'package:rose_gold_app_messenger/features/media/presentation/di/media_d_i.dart';
import 'package:rose_gold_app_messenger/features/moderation/presentation/di/moderation_d_i.dart';
import 'package:rose_gold_app_messenger/features/notifications/presentation/di/notifications_d_i.dart';
import 'package:rose_gold_app_messenger/features/presences/presentation/di/presences_d_i.dart';
import 'package:rose_gold_app_messenger/features/profile/presentation/di/profile_d_i.dart';
import 'package:rose_gold_app_messenger/features/rooms/presentation/di/rooms_d_i.dart';
import 'package:rose_gold_app_messenger/features/rooms/presentation/di/rooms_invitations_d_i.dart';
import 'package:rose_gold_app_messenger/features/rooms/presentation/di/rooms_members_d_i.dart';
import 'package:rose_gold_app_messenger/features/settings/presentation/di/settings_d_i.dart';
import 'package:rose_gold_app_messenger/features/supabase_authentication/presentation/di/auth_d_i.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final GetIt kGetIt = GetIt.instance;
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

Future<void> initDI() async {
  /// Shared Preferences
  final SharedPreferencesWithCache preferences = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(
      allowList: <String>{
        'local_theme_mode',
        'local_font_size',
        'local_font_family',
        'local_language',
        'local_invitation_notifications',
        'chat_cleared_timestamps',
      },
    ),
  );

  final PackageInfo packageInfo = await PackageInfo.fromPlatform();

  kGetIt
    ..registerSingleton<PackageInfo>(packageInfo)
    ..registerSingleton<SupabaseClient>(Supabase.instance.client)
    ..registerSingleton<SharedPreferencesWithCache>(preferences)
    ..registerSingleton<FlutterSecureStorage>(
      Platform.isMacOS ? const FlutterSecureStorage(mOptions: MacOsOptions(usesDataProtectionKeychain: false)) : const FlutterSecureStorage(),
    )
    ..registerSingleton<AppDatabase>(AppDatabase())
  //
  ;
  initFeedbackDI();
  initSupabaseAuthDI();
  initSupabasePresenceDI();
  initChatDI();
  initSupabaseRoomDI();
  initSupabaseRoomsMembersDI();
  initSupabaseRoomInvitationsDI();
  initModerationDI();
  initSettingsDI();
  initProfileDI();
  initMediaDI();
  initNotificationsDI();
}
