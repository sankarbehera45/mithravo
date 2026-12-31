/// The signed-in person. One account serves both customer and provider modes.
class Member {
  const Member({this.name, this.phone, this.googleEmail});
  final String? name;

  /// Present only after the number was confirmed with a code.
  final String? phone;

  /// Present only while a Google account is linked.
  final String? googleEmail;
}

enum AccountIssue implements Exception {
  cancelled,
  phone,
  code,
  expired,
  limited,
  inUse,
  disabled,
  connection,
  configuration,
  unavailable,
}

abstract interface class AccountGateway {
  Member? get current;
  Stream<Member?> get changes;

  /// Sends a code by SMS. Returns the challenge to confirm, or null when the
  /// device verified the number by itself.
  Future<String?> sendCode(String phone);

  /// Signs in, or adds the number when someone is already signed in.
  Future<void> confirmCode(String challenge, String code);

  /// Signs in, or adds Google when someone is already signed in.
  Future<void> continueWithGoogle();
  Future<void> signOut();

  /// Proves who is signed in to our own server. Null when signed out.
  Future<String?> idToken();
}

/// Accepts a ten-digit Indian mobile, or any number with a country code.
/// Returns the E.164 form that Firebase expects, or null.
String? normalisePhone(String input) {
  final compact = input.trim().replaceAll(RegExp(r'[\s().-]'), '');
  if (compact.startsWith('+')) {
    final indian = compact.startsWith('+91');
    return RegExp(indian ? r'^\+91[6-9]\d{9}$' : r'^\+[1-9]\d{7,14}$')
            .hasMatch(compact)
        ? compact
        : null;
  }
  final local = compact.startsWith('0') ? compact.substring(1) : compact;
  return RegExp(r'^[6-9]\d{9}$').hasMatch(local) ? '+91$local' : null;
}
