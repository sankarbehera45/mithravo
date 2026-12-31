import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mithravo/core/theme/brand.dart';
import 'package:mithravo/core/widgets/controls.dart';
import 'package:mithravo/core/widgets/feedback.dart';

void main() {
  testWidgets('editing a choice returns it to the caller', (tester) async {
    int? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: Brand.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => PrimaryAction(
              'Choose',
              onPressed: () async {
                selected = await editor<int>(
                  context,
                  'Radius',
                  Builder(
                    builder: (sheet) => Choices<int>(
                      values: const [1, 5],
                      selected: 1,
                      label: (n) => '$n km',
                      onChanged: (n) => Navigator.pop(sheet, n),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5 km'));
    await tester.pumpAndSettle();
    expect(selected, 5);
  });

  testWidgets('retry is actionable and loading has a label', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: Brand.light,
        home: Scaffold(
          body: Column(
            children: [
              Notice(
                title: 'Offline',
                detail: 'Check your connection.',
                error: true,
                action: 'Retry',
                onTap: () => calls++,
              ),
              const LoadingRows(label: 'Finding sessions'),
            ],
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Finding sessions'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(calls, 1);
  });
}
