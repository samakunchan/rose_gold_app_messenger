import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:rose_gold_app_messenger/features/notifications/domain/entities/push_notification_payload_entity.dart';
import 'package:rose_gold_app_messenger/firebase_options.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    } on Object catch (e) {
      if (kDebugMode) {
        print('Firebase background init skipped: $e');
      }
    }
  }
}

abstract class FcmDataSource {
  bool get isAvailable;
  String get platformName;
  Future<bool> requestPermission();
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;
  Stream<PushNotificationPayloadEntity> get onNotificationOpenedApp;
  Future<PushNotificationPayloadEntity?> getInitialNotification();
}

class FcmDataSourceImpl implements FcmDataSource {
  const new();

  @override
  bool get isAvailable =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS) && Firebase.apps.isNotEmpty;

  @override
  String get platformName {
    if (kIsWeb) {
      return 'web';
    }
    if (Platform.isAndroid) {
      return 'android';
    }
    if (Platform.isIOS) {
      return 'ios';
    }
    if (Platform.isMacOS) {
      return 'macos';
    }
    return Platform.operatingSystem;
  }

  @override
  Future<bool> requestPermission() async {
    if (!isAvailable) {
      return false;
    }

    final FirebaseMessaging messaging = FirebaseMessaging.instance;
    final NotificationSettings settings = await messaging.requestPermission();

    await messaging.setForegroundNotificationPresentationOptions(
      badge: true,
    );

    return settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional;
  }

  @override
  Future<String?> getToken() async {
    if (!isAvailable) {
      return null;
    }

    final FirebaseMessaging messaging = FirebaseMessaging.instance;

    // Sur iOS/macOS, getToken() exige qu'APNs ait d'abord fourni son jeton natif.
    if (Platform.isIOS || Platform.isMacOS) {
      String? apnsToken = await messaging.getAPNSToken();
      if (apnsToken == null) {
        await Future<void>.delayed(const Duration(seconds: 2));
        apnsToken = await messaging.getAPNSToken();
      }
      if (apnsToken == null) {
        return null;
      }
    }

    // On conserve l'API par jeton FCM standard (compatible FCM HTTP v1 `message.token` et tests Firebase Console)
    // ignore: deprecated_member_use
    return await messaging.getToken();
  }

  @override
  Stream<String> get onTokenRefresh {
    if (!isAvailable) {
      return const Stream<String>.empty();
    }

    // Écoute le rafraîchissement du jeton FCM standard (mode token par défaut sur Android/iOS)
    // ignore: deprecated_member_use
    return FirebaseMessaging.instance.onTokenRefresh;
  }

  @override
  Stream<PushNotificationPayloadEntity> get onNotificationOpenedApp {
    if (!isAvailable) {
      return const Stream<PushNotificationPayloadEntity>.empty();
    }

    return FirebaseMessaging.onMessageOpenedApp.map(mapRemoteMessage);
  }

  @override
  Future<PushNotificationPayloadEntity?> getInitialNotification() async {
    if (!isAvailable) {
      return null;
    }

    final RemoteMessage? initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage == null) {
      return null;
    }

    return mapRemoteMessage(initialMessage);
  }

  @visibleForTesting
  static PushNotificationPayloadEntity mapRemoteMessage(RemoteMessage message) {
    final Map<String, dynamic> data = Map<String, dynamic>.from(message.data);
    return PushNotificationPayloadEntity(
      type: data['type']?.toString(),
      invitationId: data['invitation_id']?.toString(),
      roomId: data['room_id']?.toString(),
      title: message.notification?.title,
      body: message.notification?.body,
      rawData: data,
    );
  }
}
