import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../features/account/data/firebase_account.dart';
import '../features/account/data/google_identity.dart';
import '../features/account/domain/account.dart';

/// Phone tests use their own services, so they never touch data made by hand.
const localAuthPort = int.fromEnvironment('AUTH_PORT', defaultValue: 9099);

/// Connects accounts to the local emulator, or to the project named by the
/// build's Dart defines. Returns null when neither is ready so that browsing
/// still works and no sign-in is offered.
Future<AccountGateway?> connectAccounts({
  required bool local,
  required String host,
}) async {
  final platform = defaultTargetPlatform == TargetPlatform.iOS
      ? 'ios'
      : 'android';
  // These identify an app. They are not secrets and grant no access.
  final options = local
      ? FirebaseOptions(
          // iOS stops the app unless this looks like a key: A plus 38 characters.
          apiKey: 'A-local-emulator-placeholder-not-a-key-',
          appId: '1:000000000000:$platform:0000000000000000',
          messagingSenderId: '000000000000',
          projectId: 'demo-mithravo',
        )
      : const FirebaseOptions(
          apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
          appId: String.fromEnvironment('FIREBASE_APP_ID'),
          messagingSenderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
          projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
          iosClientId: String.fromEnvironment('GOOGLE_CLIENT_ID'),
        );
  if (options.apiKey.isEmpty ||
      options.appId.isEmpty ||
      options.projectId.isEmpty) {
    return null;
  }
  try {
    await Firebase.initializeApp(options: options);
    final auth = FirebaseAuth.instance;
    if (local) {
      await auth.useAuthEmulator(host, localAuthPort);
      // The emulator has no push or reCAPTCHA check to answer.
      await auth.setSettings(appVerificationDisabledForTesting: true);
    } else if (kDebugMode && const bool.fromEnvironment('AUTH_TEST_NUMBERS')) {
      // Simulators cannot receive the silent push that proves a real app.
      // With this setting only the project's fictional test numbers work.
      await auth.setSettings(appVerificationDisabledForTesting: true);
    }
    return FirebaseAccount(
      auth,
      local
          ? const EmulatorGoogle()
          : NativeGoogle(
              clientId: const String.fromEnvironment('GOOGLE_CLIENT_ID'),
              serverClientId: const String.fromEnvironment(
                'GOOGLE_SERVER_CLIENT_ID',
              ),
            ),
    );
  } on Exception catch (error) {
    debugPrint('Accounts are unavailable: ${error.runtimeType}');
    return null;
  }
}
