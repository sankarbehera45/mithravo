import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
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

  testWidgets('a customer and a photographer complete a request together', (
    tester,
  ) async {
    Future<void> until(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final shown = tester
          .widgetList<Text>(find.byType(Text))
          .map((text) => text.data)
          .join(' | ');
      expect(finder, findsWidgets, reason: 'On screen: $shown');
      await tester.pumpAndSettle();
    }

    Future<void> press(Finder finder) async {
      await until(finder);
      await tester.ensureVisible(finder.last);
      await tester.pumpAndSettle();
      await tester.tap(finder.last);
      await tester.pumpAndSettle();
    }

    Future<void> tap(String text) => press(find.text(text));
    Future<void> tab(String name) =>
        press(find.widgetWithText(NavigationDestination, name));

    Future<void> signIn(String phone) async {
      await tab('Account');
      // The simulator keychain can hold a session from an earlier run.
      if (find.text('Sign out').evaluate().isNotEmpty) await tap('Sign out');
      await until(find.text('Mobile number'));
      await tester.enterText(find.byType(TextField), phone);
      await tap('Send code');
      await until(find.text('Code sent to $phone'));
      await tester.enterText(find.byType(TextField), await _latestCode(phone));
      await tap('Confirm');
      await until(find.text('Verified phone'));
    }

    // A fresh number keeps repeated runs independent of emulator state.
    final suffix = DateTime.now().millisecondsSinceEpoch % 100000000;
    final customer = '+9196${suffix.toString().padLeft(8, '0')}';
    final hello = 'Meet at gate $suffix';

    await app.main();
    await until(find.widgetWithText(NavigationDestination, 'Account'));
    await signIn(customer);
    await tab('Explore');
    await tap('Find photographers');
    await tap('See Anu’s times');
    await tap('Request a session');
    await press(find.byType(ChoiceChip));
    await press(find.textContaining('Everyone is 18 or older'));
    await tap('Send request');
    await until(find.text('Awaiting response'));
    for (var i = 0; i < 3; i++) {
      await tester.pageBack();
      await tester.pumpAndSettle();
    }

    // The seeded photographer answers from their own side of the app.
    await signIn('+919000000001');
    await tap('Offer services');
    await tab('Jobs');
    await tap('Awaiting response');
    await tap('Accept request');
    await tap('Accept request');
    await until(find.text('Waiting for payment'));
    await tester.pageBack();
    await tester.pumpAndSettle();

    await signIn(customer);
    await tap('Book a session');
    await tab('Bookings');
    await tap('Waiting for payment');
    await tap('Pay ₹1,800');
    await tap('Make test payment');
    await until(find.text('Confirmed'));
    await tester.enterText(find.byType(TextField), hello);
    await press(find.byTooltip('Send message'));
    await until(find.text(hello));
    await tap('Cancel booking');
    await tester.enterText(find.byType(TextField).last, 'Finished testing');
    await tester.pumpAndSettle();
    await tap('Cancel booking');
    await until(find.text('Cancelled'));
    await until(find.text('₹1,800 refunded in full.'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tab('Account');
    await tap('Delete my account');
    await tap('Delete my account');
    await until(find.text('Mobile number'));
    expect(FirebaseAuth.instance.currentUser, isNull);
  });
}
