import 'dart:async';

import '../../../../core/view_model.dart';
import '../../domain/account.dart';
import 'account_view_model.dart';

/// Asks for a number, then for the code sent to it.
class PhoneViewModel extends ViewModel {
  PhoneViewModel(this._account);
  final AccountGateway _account;

  String? _sentTo;
  String? _challenge;
  String? _error;
  bool _busy = false;
  bool _canResend = false;
  Timer? _resend;

  String? get sentTo => _sentTo;
  bool get waitingForCode => _challenge != null;
  String? get error => _error;
  bool get busy => _busy;
  bool get canResend => _canResend;

  /// Returns true when the device proved the number without needing a code.
  Future<bool> send(String input) async {
    final phone = normalisePhone(input);
    if (phone == null) {
      update(
        () => _error = 'Enter a 10-digit mobile number, or start with + and your country code.',
      );
      return false;
    }
    return _run(() async {
      final challenge = await _account.sendCode(phone);
      if (challenge == null) return true;
      update(() {
        _challenge = challenge;
        _sentTo = phone;
        _canResend = false;
        _resend?.cancel();
        _resend = Timer(
          const Duration(seconds: 30),
          () => update(() => _canResend = true),
        );
      });
      return false;
    });
  }

  /// Returns true when the number is verified.
  Future<bool> confirm(String code) async {
    final challenge = _challenge;
    if (challenge == null) return false;
    if (code.length != 6) {
      update(() => _error = 'Enter the 6-digit code from the SMS.');
      return false;
    }
    return _run(() async {
      await _account.confirmCode(challenge, code);
      return true;
    });
  }

  void changeNumber() => update(() {
    _resend?.cancel();
    _challenge = null;
    _error = null;
  });

  Future<bool> _run(Future<bool> Function() action) async {
    if (_busy) return false;
    update(() {
      _busy = true;
      _error = null;
    });
    try {
      return await action();
    } on AccountIssue catch (issue) {
      update(() => _error = accountMessage(issue));
      return false;
    } finally {
      update(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _resend?.cancel();
    super.dispose();
  }
}
