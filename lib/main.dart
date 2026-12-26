import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/core/security/secure_local_storage.dart';
import 'package:rose_gold_app_messenger/features/notifications/data/datasources/fcm_data_source.dart';
import 'package:rose_gold_app_messenger/features/supabase_authentication/presentation/signals/auth_signals.dart';
import 'package:rose_gold_app_messenger/firebase_options.dart';
import 'package:rose_gold_app_messenger/main_app.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timeago/timeago.dart' as timeago;

void main() async {
  await dotenv.load();
  WidgetsFlutterBinding.ensureInitialized();

  /// Firebase initialization (Android, iOS, macOS via FlutterFire)
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS)) {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    } on Object catch (e) {
      if (kDebugMode) {
        print('Initialisation Firebase ignorée: $e');
      }
    }
  }

  /// Supprime les logs dans la console.
  SignalsObserver.instance = null;

  await initializeDateFormatting();
  timeago.setLocaleMessages('fr', timeago.FrMessages());
  timeago.setLocaleMessages('fr_short', timeago.FrShortMessages());

  /// Supabase initialization
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_APP_URL'] ?? '',
    publishableKey: dotenv.env['SUPABASE_PUBLISHABLE_KEY'] ?? '',
    authOptions: FlutterAuthClientOptions(
      localStorage: SecureLocalStorage(
        Platform.isMacOS ? const FlutterSecureStorage(mOptions: MacOsOptions(usesDataProtectionKeychain: false)) : const FlutterSecureStorage(),
        supabasePersistSessionKey,
      ),
    ),
  );

  /// D.I
  await initDI();
  final AuthSignals authSignals = kGetIt<AuthSignals>();
  await authSignals.checkSavedCredentials();

  kGetIt<SupabaseClient>().auth.onAuthStateChange.listen((AuthState data) async {
    final AuthChangeEvent event = data.event;
    final Session? session = data.session;

    if (event == .initialSession && session != null) {
      await authSignals.checkSession();
    }

    if (event == .passwordRecovery && !authSignals.isLoading.value) {
      authSignals.showPasswordScreen.value = true;
      if (kDebugMode) {
        print('Redirection vers le changement de mot de passe');
      }
      rootNavigatorKey.currentState?.popUntil((Route<dynamic> route) => route.isFirst);
    }
  });

  runApp(const MainApp());
}
