import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mithravo/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'guest searches seeded Firebase service and edits the destination',
    (tester) async {
      await app.main();
      await tester.pumpAndSettle();

      Future<void> tap(String text) async {
        final label = find.text(text);
        await tester.ensureVisible(label);
        await tester.pumpAndSettle();
        await tester.tap(label);
        await tester.pumpAndSettle();
      }

      await tap('5 km · No limit');
      await tester.enterText(find.byType(TextField), '2000');
      await tap('Apply filters');
      await tap('Find photographers');
      expect(find.text('Anu'), findsOneWidget);
      expect(find.text('Kiran'), findsOneWidget);
      expect(find.text('Maya'), findsNothing);
      expect(find.text('Ravi'), findsNothing);
      await tap('See Anu’s times');
      expect(find.text('Open times'), findsOneWidget);
      expect(find.textContaining('Speaks Telugu, English'), findsOneWidget);
      expect(find.text('₹1,800 total'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap('Edit search');
      await tap('Gachibowli');
      await tap('Madhapur');
      await tap('Find photographers');
      expect(find.text('No matching sessions'), findsOneWidget);
      await tap('Reset filters');
      expect(find.text('Madhapur'), findsOneWidget);
      expect(find.text('5 km · No limit'), findsOneWidget);
    },
  );
}
