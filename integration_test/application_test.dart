import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mithravo/features/provider/presentation/view_models/application_view_model.dart';
import 'package:mithravo/app/firebase.dart';
import 'package:mithravo/main.dart' as app;

// Needs the seeded local services. Uses a fresh number, so it can run again.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a new person drafts a photographer sign-up and finds it again', (
    tester,
  ) async {
    Future<void> until(Finder finder) async {
      for (var i = 0; i < 150 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final shown = tester
          .widgetList<Text>(find.byType(Text))
          .map((text) => text.data)
          .join(' | ');
      expect(finder, findsOneWidget, reason: 'On screen: $shown');
      await tester.pumpAndSettle();
    }

    Future<void> tap(String text) async {
      await until(find.text(text));
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    Future<void> type(Answer answer, String value) async {
      await until(find.byKey(ValueKey(answer)));
      await tester.ensureVisible(find.byKey(ValueKey(answer)));
      await tester.enterText(find.byKey(ValueKey(answer)), value);
      await tester.pumpAndSettle();
    }

    final suffix = DateTime.now().millisecondsSinceEpoch % 100000000;
    final phone = '+9197${suffix.toString().padLeft(8, '0')}';
    await app.main();
    final accountTab = find.widgetWithText(NavigationDestination, 'Account');
    await until(accountTab);
    await tester.tap(accountTab);
    await tester.pumpAndSettle();
    if (find.text('Sign out').evaluate().isNotEmpty) await tap('Sign out');
    await until(find.text('Mobile number'));
    await tester.enterText(find.byType(TextField), phone);
    await tap('Send code');
    await until(find.text('Code sent to $phone'));
    final reply = await http.get(
      Uri.parse(
        'http://127.0.0.1:$localAuthPort/emulator/v1/projects/demo-mithravo/verificationCodes',
      ),
    );
    final codes = (jsonDecode(reply.body) as Map)['verificationCodes'] as List;
    final code = codes.lastWhere((row) => (row as Map)['phoneNumber'] == phone);
    await tester.enterText(
      find.byType(TextField),
      (code as Map)['code'] as String,
    );
    await tap('Confirm');
    await tap('Offer your services');

    await type(Answer.performerName, 'Meera');
    await type(Answer.about, 'Quiet outdoor portraits.');
    await tap('Telugu');
    await type(Answer.experienceYears, '4');
    await tap('Gachibowli');
    await tap('5 km');
    await tap('Continue');
    await until(find.text('Step 2 of 3'));
    await tap('Solo');
    await type(Answer.totalRupees, '1800');
    await tap('45 min');
    await tap('3 days');
    await type(Answer.inclusions, '12 edited portraits');
    await type(Answer.exclusions, 'Prints');
    await tap('Continue');
    await until(find.text('Step 3 of 3'));
    await until(find.textContaining('Add Google to confirm'));
    await tap('Save and exit');

    // Leaving and coming back must find the same draft on the server.
    await tap('Offer your services');
    await until(find.text('Meera'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap('Sign out');
    await until(find.text('Mobile number'));
  });
}
