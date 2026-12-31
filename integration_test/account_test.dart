import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mithravo/features/account/data/google_identity.dart';
import 'package:mithravo/app/firebase.dart';
import 'package:mithravo/main.dart' as app;

// Needs the local Auth emulator, which publishes the codes it would have sent.
Future<String> _latestCode(String phone) async {
  final reply = await http.get(
    Uri.parse(
      'http://127.0.0.1:$localAuthPort/emulator/v1/projects/demo-mithravo/verificationCodes',
    ),
  );
  final codes = (jsonDecode(reply.body) as Map)['verificationCodes'] as List;
  return codes.lastWhere((row) => (row as Map)['phoneNumber'] == phone)['code']
      as String;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Google then phone stay on one account and either signs in', (
    tester,
  ) async {
    Future<void> until(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsOneWidget);
      await tester.pumpAndSettle();
    }

    Future<void> tap(String text) async {
      await until(find.text(text));
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    const email = '${EmulatorGoogle.person}@example.com';

    // A fresh number keeps repeated runs independent of emulator state.
    final suffix = DateTime.now().millisecondsSinceEpoch % 100000000;
    final phone = '+9198${suffix.toString().padLeft(8, '0')}';

    Future<void> verifyPhone() async {
      await tester.enterText(find.byType(TextField), phone);
      await tap('Send code');
      await until(find.text('Code sent to $phone'));
      await tester.enterText(find.byType(TextField), await _latestCode(phone));
      await tap('Confirm');
      await until(find.text('Verified phone'));
    }

    await app.main();
    final accountTab = find.widgetWithText(NavigationDestination, 'Account');
    await until(accountTab);
    await tester.tap(accountTab);
    await tester.pumpAndSettle();
    // The simulator keychain can hold a session from an earlier run.
    if (find.text('Sign out').evaluate().isNotEmpty) await tap('Sign out');

    await verifyPhone();
    if (find.text('Add Google').evaluate().isNotEmpty) await tap('Add Google');
    await until(find.text(email));
    await tap('Sign out');
    await tap('Continue with Google');
    await until(find.text(email));
    expect(find.text(phone), findsOneWidget);
    await tap('Sign out');
    await verifyPhone();
    expect(find.text(email), findsOneWidget);
    // The local Google visitor can belong to one account, so free it to rerun.
    await FirebaseAuth.instance.currentUser!.delete();
    await until(find.text('Mobile number'));
  });
}
