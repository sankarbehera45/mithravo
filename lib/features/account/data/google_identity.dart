import 'dart:convert';

import 'package:google_sign_in/google_sign_in.dart';

import '../domain/account.dart';

/// Supplies a Google ID token that Firebase Authentication can check.
abstract interface class GoogleIdentity {
  Future<String> idToken();
  Future<void> signOut();
}

class NativeGoogle implements GoogleIdentity {
  NativeGoogle({required this.clientId, required this.serverClientId});
  final String clientId;
  final String serverClientId;
  Future<void>? _ready;

  Future<void> _initialize() => _ready ??= GoogleSignIn.instance.initialize(
    clientId: clientId.isEmpty ? null : clientId,
    serverClientId: serverClientId.isEmpty ? null : serverClientId,
  );

  @override
  Future<String> idToken() async {
    // Without these IDs the native SDK stops the app instead of failing.
    if (clientId.isEmpty && serverClientId.isEmpty) {
      throw AccountIssue.configuration;
    }
    try {
      await _initialize();
      final account = await GoogleSignIn.instance.authenticate();
      return account.authentication.idToken ??
          (throw AccountIssue.configuration);
    } on GoogleSignInException catch (error) {
      throw switch (error.code) {
        GoogleSignInExceptionCode.canceled => AccountIssue.cancelled,
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          AccountIssue.configuration,
        _ => AccountIssue.unavailable,
      };
    }
  }

  @override
  Future<void> signOut() async {
    if (_ready == null) return;
    await _initialize();
    await GoogleSignIn.instance.signOut();
  }
}

/// A fictional visitor. Only the Auth emulator accepts this unsigned token.
class EmulatorGoogle implements GoogleIdentity {
  const EmulatorGoogle();

  @override
  Future<String> idToken() async => jsonEncode({
    'sub': 'local-visitor',
    'email': 'visitor@example.com',
    'email_verified': true,
    'name': 'Local Visitor',
  });

  @override
  Future<void> signOut() async {}
}
