import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mithravo/main.dart' as app;

// Runs against the connected Firebase project with one of its fictional test
// numbers. See docs/07-firebase-setup.md for the command.
const _phone = String.fromEnvironment('TEST_PHONE');
const _code = String.fromEnvironment('TEST_CODE');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a test number signs in to the connected project', (
    tester,
  ) async {
    Future<void> until(Finder finder) async {
      for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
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

    await app.main();
    final accountTab = find.widgetWithText(NavigationDestination, 'Account');
    await until(accountTab);
    await tester.tap(accountTab);
    await tester.pumpAndSettle();
    expect(find.textContaining('Local test accounts'), findsNothing);
    if (find.text('Sign out').evaluate().isNotEmpty) await tap('Sign out');
    await until(find.text('Mobile number'));
    await tester.enterText(find.byType(TextField), _phone);
    await tap('Send code');
    await until(find.text('Code sent to $_phone'));
    await tester.enterText(find.byType(TextField), _code);
    await tap('Confirm');
    await until(find.text('Verified phone'));
    expect(find.text(_phone), findsOneWidget);
    await tap('Sign out');
    await until(find.text('Mobile number'));
  }, skip: _phone.isEmpty || _code.isEmpty);
}
