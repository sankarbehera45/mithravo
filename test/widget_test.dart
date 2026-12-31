import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mithravo/app/mithravo.dart';
import 'package:mithravo/features/discovery/domain/search.dart';
import 'package:mithravo/features/location/domain/locality.dart';

class _Denied implements AreaLocator {
  @override
  Future<Locality> suggest() async => throw LocationIssue.denied;
}

class _Search implements OfferSearch {
  bool offline = false;
  final requests = <Criteria>[];

  @override
  Future<SearchPage> find(Criteria criteria, {Cursor? after}) async {
    requests.add(criteria);
    if (offline) throw SearchIssue.connection;
    return (items: <Offer>[], after: null);
  }
}

Future<void> tap(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('choosing an Indian calendar day can be undone', (tester) async {
    await tester.pumpWidget(Mithravo(search: _Search(), locator: _Denied()));
    await tap(tester, 'Any date');
    await tap(tester, 'OK');
    expect(find.text('Any date'), findsNothing);
    final clear = find.byTooltip('Clear date');
    await tester.ensureVisible(clear);
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(find.text('Any date'), findsOneWidget);
  });

  testWidgets('Mithravo starts with public discovery and accessible controls', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(Mithravo(search: _Search(), locator: _Denied()));
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
      'Mithravo',
    );
    expect(find.text('Mithravo'), findsOneWidget);
    expect(find.text('Find photographers'), findsOneWidget);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  });

  testWidgets(
    'denied location still allows manual search and unsupported feedback',
    (tester) async {
      await tester.pumpWidget(Mithravo(search: _Search(), locator: _Denied()));
      await tap(tester, 'Gachibowli');
      await tap(tester, 'Use current location');
      expect(find.textContaining('Location access is off'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Pune');
      await tester.pumpAndSettle();
      expect(find.textContaining('Outside our pilot'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'madha');
      await tester.pumpAndSettle();
      await tap(tester, 'Madhapur');
      expect(find.text('Madhapur'), findsOneWidget);
    },
  );

  testWidgets('budget validation, retry and empty filter reset', (
    tester,
  ) async {
    final search = _Search()..offline = true;
    await tester.pumpWidget(Mithravo(search: search, locator: _Denied()));
    await tap(tester, 'No limit');
    await tester.enterText(find.byType(TextField), '0');
    await tap(tester, 'Apply budget');
    expect(find.textContaining('above ₹0'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '2000');
    await tap(tester, 'Apply budget');
    await tap(tester, 'Solo');
    await tap(tester, 'Find photographers');
    expect(find.textContaining('Check your connection'), findsOneWidget);
    search.offline = false;
    await tap(tester, 'Try again');
    expect(search.requests, hasLength(2));
    expect(search.requests.last.budgetPaise, 200000);
    expect(search.requests.last.style, 'solo');
    await tap(tester, 'Reset filters');
    expect(find.text('No limit'), findsOneWidget);
  });

  testWidgets(
    'compact screen at double text size keeps radius and search reachable',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final search = _Search();
      await tester.pumpWidget(Mithravo(search: search, locator: _Denied()));
      await tap(tester, '5 km');
      await tester.ensureVisible(find.byTooltip('Increase by one kilometre'));
      await tester.tap(find.byTooltip('Increase by one kilometre'));
      await tester.pumpAndSettle();
      await tap(tester, 'Apply radius');
      await tap(tester, 'Find photographers');
      expect(search.requests.single.radiusKm, 6);
      expect(tester.takeException(), isNull);
    },
  );
}
