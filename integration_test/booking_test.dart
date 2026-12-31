import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mithravo/main.dart' as app;

// Needs the local Auth emulator, which publishes the codes it would have sent.
Future<String> _latestCode(String phone) async {
  final reply = await http.get(
    Uri.parse(
      'http://127.0.0.1:9099/emulator/v1/projects/demo-mithravo/verificationCodes',
    ),
  );
  final codes = (jsonDecode(reply.body) as Map)['verificationCodes'] as List;
  return codes.lastWhere((row) => (row as Map)['phoneNumber'] == phone)['code']
      as String;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'verified guest requests, checks history and withdraws a session',
    (tester) async {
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

      // A fresh number keeps repeated runs independent of emulator state.
      final suffix = DateTime.now().millisecondsSinceEpoch % 100000000;
      final phone = '+9198${suffix.toString().padLeft(8, '0')}';

      Future<void> verifyPhone() async {
        await tester.enterText(find.byType(TextField), phone);
        await tap('Send code');
        await until(find.text('Code sent to $phone'));
        await tester.enterText(
          find.byType(TextField),
          await _latestCode(phone),
        );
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

      await tap('Explore');
      await tap('Find photographers');
      await tap('See Anu’s times');
      await tap('Request a session');
      await tester.tap(find.byType(ChoiceChip).first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(CheckboxListTile).first);
      await tester.tap(find.byType(CheckboxListTile).first);
      await tester.pumpAndSettle();
      await tap('Send request');
      await until(find.text('Awaiting response'));
      for (var i = 0; i < 3; i++) {
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      await tap('Bookings');
      await tap('Anu · Awaiting response');
      await tap('Withdraw request');
      await tester.tap(find.text('Withdraw request').last);
      await tester.pumpAndSettle();
      await until(find.text('Withdrawn'));
      await FirebaseAuth.instance.signOut();
    },
  );
}
