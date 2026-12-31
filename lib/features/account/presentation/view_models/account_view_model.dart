import 'dart:async';

import '../../../../core/view_model.dart';
import '../../domain/account.dart';

String accountMessage(AccountIssue issue) => switch (issue) {
  AccountIssue.cancelled => '',
  AccountIssue.phone => 'Check the number and try again.',
  AccountIssue.code => 'That code doesn’t match. Check the SMS and try again.',
  AccountIssue.expired => 'That code has expired. Send a new one.',
  AccountIssue.limited => 'Too many attempts. Please wait a while and retry.',
  AccountIssue.inUse =>
    'This already belongs to another Mithravo account. '
        'Sign out and use it to sign in instead.',
  AccountIssue.disabled => 'This account is paused, so you can’t sign in.',
  AccountIssue.connection => 'Check your connection and try again.',
  AccountIssue.configuration => 'This way to sign in isn’t open yet.',
  AccountIssue.unavailable => 'Something went wrong. Please try again.',
};

class AccountViewModel extends ViewModel {
  AccountViewModel(this._account) : _member = _account.current {
    _changes = _account.changes.listen(
      (member) => update(() => _member = member),
    );
  }
  final AccountGateway _account;
  late final StreamSubscription<Member?> _changes;

  Member? _member;
  bool _busy = false;
  String? _error;

  Member? get member => _member;
  bool get busy => _busy;
  String? get error => _error;

  Future<void> continueWithGoogle() => _run(_account.continueWithGoogle);
  Future<void> signOut() => _run(_account.signOut);

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    update(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on AccountIssue catch (issue) {
      if (issue != AccountIssue.cancelled) {
        update(() => _error = accountMessage(issue));
      }
    } finally {
      update(() => _busy = false);
    }
  }

  @override
  void dispose() {
    unawaited(_changes.cancel());
    super.dispose();
  }
}
