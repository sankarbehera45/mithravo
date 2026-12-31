import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mithravo/core/theme/brand.dart';
import 'package:mithravo/features/account/data/firebase_account.dart';
import 'package:mithravo/features/account/data/google_identity.dart';
import 'package:mithravo/features/account/domain/account.dart';
import 'package:mithravo/features/account/presentation/views/account_page.dart';

class _Accounts implements AccountGateway {
  @override
  Member? current;
  final _events = StreamController<Member?>.broadcast();
  final sent = <String>[];
  AccountIssue? issue;

  void _set(Member? member) => _events.add(current = member);

  @override
  Stream<Member?> get changes => _events.stream;

  @override
  Future<String?> sendCode(String phone) async {
    if (issue case final issue?) throw issue;
    sent.add(phone);
    return 'challenge';
  }

  @override
  Future<void> confirmCode(String challenge, String code) async {
    if (code != '123456') throw AccountIssue.code;
    _set(Member(phone: sent.last, googleEmail: current?.googleEmail));
  }

  @override
  Future<void> continueWithGoogle() async {
    if (issue case final issue?) throw issue;
    _set(Member(phone: current?.phone, googleEmail: 'visitor@example.com'));
  }

  @override
  Future<void> signOut() async => _set(null);

  @override
  Future<String?> idToken() async => null;
}

Future<void> _open(WidgetTester tester, _Accounts accounts) =>
    tester.pumpWidget(
      MaterialApp(
        theme: Brand.light,
        home: AccountPage(accounts, local: false),
      ),
    );

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  test('phone numbers become E.164 or are refused', () {
    expect(normalisePhone('98765 43210'), '+919876543210');
    expect(normalisePhone('09876543210'), '+919876543210');
    expect(normalisePhone('+91 98765-43210'), '+919876543210');
    expect(normalisePhone('+1 (650) 555-3434'), '+16505553434');
    for (final bad in ['', '12345', '1234567890', '+9112345', '+0123456789']) {
      expect(normalisePhone(bad), isNull, reason: bad);
    }
  });

  test('Firebase codes map to messages and unknown codes stay generic', () {
    expect(accountIssue('invalid-verification-code'), AccountIssue.code);
    expect(accountIssue('session-expired'), AccountIssue.expired);
    expect(accountIssue('credential-already-in-use'), AccountIssue.inUse);
    expect(accountIssue('operation-not-allowed'), AccountIssue.configuration);
    expect(accountIssue('something-new'), AccountIssue.unavailable);
  });

  test('Google without client IDs fails before the native SDK starts', () {
    final google = NativeGoogle(clientId: '', serverClientId: '');
    expect(google.idToken(), throwsA(AccountIssue.configuration));
  });

  testWidgets('phone sign-in checks input, a wrong code and resend timing', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final accounts = _Accounts();
    await _open(tester, accounts);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await tester.enterText(find.byType(TextField), '12345');
    await _tap(tester, 'Send code');
    expect(find.textContaining('Enter a 10-digit'), findsOneWidget);
    expect(accounts.sent, isEmpty);
    await tester.enterText(find.byType(TextField), '9876543210');
    await _tap(tester, 'Send code');
    expect(find.text('Code sent to +919876543210'), findsOneWidget);
    await _tap(tester, 'New code in 30 seconds');
    expect(accounts.sent, hasLength(1));
    await tester.pump(const Duration(seconds: 31));
    await _tap(tester, 'Send a new code');
    expect(accounts.sent, hasLength(2));
    await tester.enterText(find.byType(TextField), '000000');
    await _tap(tester, 'Confirm');
    expect(find.textContaining('doesn’t match'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '123456');
    await _tap(tester, 'Confirm');
    expect(find.text('Verified phone'), findsOneWidget);
    await _tap(tester, 'Sign out');
    expect(find.text('Mobile number'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('Google sign-in asks for a phone and keeps both', (tester) async {
    final accounts = _Accounts()..issue = AccountIssue.cancelled;
    await _open(tester, accounts);
    await _tap(tester, 'Continue with Google');
    expect(find.text('Continue with Google'), findsOneWidget);
    accounts.issue = AccountIssue.connection;
    await _tap(tester, 'Continue with Google');
    expect(find.textContaining('Check your connection'), findsOneWidget);
    accounts.issue = null;
    await _tap(tester, 'Continue with Google');
    expect(find.text('visitor@example.com'), findsOneWidget);
    expect(find.text('Verified phone'), findsNothing);
    await _tap(tester, 'Verify your phone');
    await tester.enterText(find.byType(TextField), '9876543210');
    await _tap(tester, 'Send code');
    await tester.enterText(find.byType(TextField), '123456');
    await _tap(tester, 'Confirm');
    expect(find.text('+919876543210'), findsOneWidget);
    expect(find.text('visitor@example.com'), findsOneWidget);
  });

  testWidgets('sign-in fits a compact screen at double text size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, _Accounts());
    await tester.enterText(find.byType(TextField), '9876543210');
    await _tap(tester, 'Send code');
    await tester.ensureVisible(find.text('Change number'));
    expect(tester.takeException(), isNull);
  });
}
