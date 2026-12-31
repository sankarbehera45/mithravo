import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../domain/account.dart';
import 'google_identity.dart';

class FirebaseAccount implements AccountGateway {
  FirebaseAccount(this._auth, this._google);
  final FirebaseAuth _auth;
  final GoogleIdentity _google;

  @override
  Member? get current => _member(_auth.currentUser);

  @override
  Stream<Member?> get changes => _auth.userChanges().map(_member);

  @override
  Future<String?> sendCode(String phone) => _guard(() async {
    final sent = Completer<String?>();
    await _auth.verifyPhoneNumber(
      phoneNumber: phone,
      // Codes are typed by the person, so Android does not read incoming SMS.
      timeout: Duration.zero,
      codeSent: (id, _) {
        if (!sent.isCompleted) sent.complete(id);
      },
      verificationFailed: (error) {
        if (!sent.isCompleted) sent.completeError(error);
      },
      // Some Android devices prove the number without a code.
      verificationCompleted: (credential) async {
        if (sent.isCompleted) return;
        try {
          await _use(credential);
          if (!sent.isCompleted) sent.complete(null);
        } catch (error) {
          if (!sent.isCompleted) sent.completeError(error);
        }
      },
      codeAutoRetrievalTimeout: (_) {},
    );
    return sent.future.timeout(const Duration(seconds: 90));
  });

  @override
  Future<void> confirmCode(String challenge, String code) => _guard(
    () => _use(
      PhoneAuthProvider.credential(verificationId: challenge, smsCode: code),
    ),
  );

  @override
  Future<void> continueWithGoogle() => _guard(
    () async =>
        _use(GoogleAuthProvider.credential(idToken: await _google.idToken())),
  );

  @override
  Future<void> signOut() => _guard(() async {
    await _auth.signOut();
    try {
      await _google.signOut();
    } on Exception {
      // Firebase has already ended the session. Google only forgets its chooser.
    }
  });

  @override
  Future<String?> idToken() =>
      _guard(() async => _auth.currentUser?.getIdToken());

  // Linking keeps one account when a second way to sign in is added.
  Future<void> _use(AuthCredential credential) async {
    final user = _auth.currentUser;
    if (user == null) {
      await _auth.signInWithCredential(credential);
    } else {
      await user.linkWithCredential(credential);
    }
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (error) {
      throw accountIssue(error.code);
    } on TimeoutException {
      throw AccountIssue.connection;
    } on AccountIssue {
      rethrow;
    } on Exception {
      throw AccountIssue.unavailable;
    }
  }
}

Member? _member(User? user) {
  if (user == null) return null;
  final google = user.providerData
      .where((info) => info.providerId == GoogleAuthProvider.PROVIDER_ID)
      .firstOrNull;
  String? filled(String? value) =>
      value == null || value.trim().isEmpty ? null : value;
  return Member(
    name: filled(user.displayName) ?? filled(google?.displayName),
    phone: filled(user.phoneNumber),
    googleEmail: filled(google?.email),
  );
}

AccountIssue accountIssue(String code) => switch (code) {
  'invalid-phone-number' || 'missing-phone-number' => AccountIssue.phone,
  'invalid-verification-code' ||
  'missing-verification-code' => AccountIssue.code,
  'session-expired' ||
  'code-expired' ||
  'invalid-verification-id' => AccountIssue.expired,
  'too-many-requests' || 'quota-exceeded' => AccountIssue.limited,
  'credential-already-in-use' ||
  'account-exists-with-different-credential' ||
  'email-already-in-use' ||
  'provider-already-linked' => AccountIssue.inUse,
  'user-disabled' => AccountIssue.disabled,
  'network-request-failed' => AccountIssue.connection,
  'web-context-cancelled' || 'web-context-canceled' => AccountIssue.cancelled,
  'operation-not-allowed' ||
  'app-not-authorized' ||
  'invalid-api-key' ||
  'billing-not-enabled' => AccountIssue.configuration,
  _ => AccountIssue.unavailable,
};
