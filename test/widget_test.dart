import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mithravo/app/mithravo.dart';
import 'package:mithravo/features/discovery/presentation/views/details.dart';
import 'package:mithravo/features/discovery/domain/search.dart';
import 'package:mithravo/features/location/domain/locality.dart';
import 'package:mithravo/features/discovery/presentation/views/quick_filters.dart';
import 'package:mithravo/features/discovery/presentation/views/skyline.dart';
import 'package:mithravo/features/discovery/presentation/views/session_calendar.dart';

class _Denied implements AreaLocator {
  @override
  Future<Locality> suggest() async => throw LocationIssue.denied;
}

class _Search implements OfferSearch {
  bool offline = false;
  List<Offer> offers = [];
  SearchIssue? detailsIssue;
  final requests = <Criteria>[];

  @override
  Future<SearchPage> find(Criteria criteria, {Cursor? after}) async {
    requests.add(criteria);
    if (offline) throw SearchIssue.connection;
    return (items: offers, after: null);
  }

  @override
  Future<OfferDetails> details(Criteria criteria, String id) async {
    if (detailsIssue case final issue?) throw issue;
    return OfferDetails(
      offer: _anu(190000, id: id),
      about: 'Portraits in natural light.',
      languages: ['Telugu', 'English'],
      experienceYears: 4,
      openings: [
        DateTime.utc(2027, 1, 3, 10, 30),
        DateTime.utc(2027, 1, 3, 11, 30),
      ],
    );
  }
}

Offer _anu(int paise, {String id = 'q1'}) => Offer(
  id: id,
  name: 'Anu',
  style: 'solo',
  distanceM: 1200,
  totalPaise: paise,
  durationMinutes: 45,
  inclusions: '12 edited portraits',
  exclusions: 'Prints',
  deliveryDays: 3,
  nextStart: DateTime.utc(2027, 1, 3, 10, 30),
);

Future<void> tap(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('closing filters discards distance and budget together', (
    tester,
  ) async {
    final search = _Search();
    await tester.pumpWidget(Mithravo(search: search, locator: _Denied()));
    await tap(tester, '5 km · No limit');
    await tester.tap(find.byTooltip('Increase by one kilometre'));
    await tester.enterText(find.byType(TextField), '2000');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, 'Find photographers');
    expect(search.requests.single.radiusKm, 5);
    expect(search.requests.single.budgetPaise, isNull);
  });

  testWidgets('sort menu changes order without repeating search', (
    tester,
  ) async {
    final search = _Search()..offers = [_anu(200000), _anu(180000, id: 'q2')];
    await tester.pumpWidget(Mithravo(search: search, locator: _Denied()));
    await tap(tester, 'Find photographers');
    await tap(tester, 'Nearest');
    await tap(tester, 'Lowest price');
    expect(
      tester.getTopLeft(find.text('₹1,800')).dy,
      lessThan(tester.getTopLeft(find.text('₹2,000')).dy),
    );
    expect(search.requests, hasLength(1));
  });

  testWidgets('a changed date is called out and alternatives can be opened', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Details(
          offer: _anu(180000),
          criteria: Criteria(
            area: Locality.madhapur,
            date: DateTime(2027, 1, 4),
          ),
          search: _Search(),
          local: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('no longer available'), findsOneWidget);
    expect(find.text('Sun, 3 Jan 2027'), findsNothing);
    await tap(tester, 'See other dates');
    expect(find.text('Sun, 3 Jan 2027'), findsOneWidget);
  });

  testWidgets('sample photos open full screen only in the local catalogue', (
    tester,
  ) async {
    final search = _Search()..offers = [_anu(180000, id: 'anu')];
    for (final local in [false, true]) {
      await tester.pumpWidget(
        Mithravo(
          key: UniqueKey(),
          search: search,
          locator: _Denied(),
          local: local,
        ),
      );
      await tap(tester, 'Find photographers');
      await tap(tester, 'See Anu’s times');
      final enlarge = find.bySemanticsLabel('Enlarge sample photograph');
      if (!local) {
        expect(enlarge, findsNothing);
        expect(find.byType(Image), findsNothing);
        continue;
      }
      expect(enlarge, findsOneWidget);
      await tester.ensureVisible(enlarge);
      await tester.tap(enlarge);
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('₹1,900 total'), findsOneWidget);
    }
  });

  testWidgets(
    'Monday-first calendar distinguishes next openings from unmarked days',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showSessionCalendar(
                  context,
                  first: DateTime(2027, 1, 1),
                  selected: DateTime(2027, 1, 3),
                  local: true,
                  preview: () async => (items: [_anu(180000)], after: null),
                ),
                child: const Text('Calendar'),
              ),
            ),
          ),
        ),
      );
      await tap(tester, 'Calendar');
      expect(find.text('Solo portraits · Next opening'), findsOneWidget);
      expect(
        tester.getCenter(find.text('Mon')).dx,
        closeTo(tester.getCenter(find.text('4')).dx, 1),
      );
      expect(
        tester.getCenter(find.text('Fri')).dx,
        closeTo(tester.getCenter(find.text('1')).dx, 1),
      );
      await tap(tester, '14');
      expect(find.text('No highlighted times'), findsOneWidget);
    },
  );

  testWidgets('calendar honors reduced motion at large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(Mithravo(search: _Search(), locator: _Denied()));
    await tap(tester, 'Any date');
    final days = tester.widgetList<AnimatedScale>(
      find.descendant(
        of: find.byType(PageView),
        matching: find.byType(AnimatedScale),
      ),
    );
    expect(days, isNotEmpty);
    expect(days.every((day) => day.duration == Duration.zero), isTrue);
    final apply = find.textContaining('Use ');
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Clear date'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('calendar date and style apply to search and can be reset', (
    tester,
  ) async {
    final search = _Search();
    await tester.pumpWidget(Mithravo(search: search, locator: _Denied()));
    await tester.pumpAndSettle();
    final today = indiaTime(DateTime.now());
    final next = DateTime(today.year, today.month, today.day + 1);
    await tap(tester, 'Any date');
    await tap(
      tester,
      'Use ${DateFormat('EEE, d MMM y', 'en_US').format(next)}',
    );
    await tap(tester, 'Couple');
    await tap(tester, 'Find photographers');
    expect(search.requests.last.date, next);
    expect(search.requests.last.style, 'couple');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, 'Reset filters');
    expect(find.text('Any date'), findsOneWidget);
    expect(
      tester.widget<StylePicker>(find.byType(StylePicker)).selected,
      isNull,
    );
  });

  testWidgets('reduced motion starts with the skyline settled', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(Mithravo(search: _Search(), locator: _Denied()));
    final bridge = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((p) => p.painter)
        .whereType<LakeBridge>()
        .single;
    expect(bridge.progress, 1);
    await tap(tester, 'Solo');
    expect(
      tester.widget<StylePicker>(find.byType(StylePicker)).selected,
      'solo',
    );
  });

  testWidgets('swipe months, cancel a change and apply a new day', (
    tester,
  ) async {
    await tester.pumpWidget(Mithravo(search: _Search(), locator: _Denied()));
    await tap(tester, 'Any date');
    await tester.fling(find.byType(PageView), const Offset(-450, 0), 1000);
    await tester.pumpAndSettle();
    await tester.tap(find.text('12'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Any date'), findsOneWidget);
    await tap(tester, 'Any date');
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('12'));
    await tester.pumpAndSettle();
    final apply = find.textContaining('Use ');
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(find.textContaining('12 '), findsOneWidget);
  });

  testWidgets('choosing an Indian calendar day can be undone', (tester) async {
    await tester.pumpWidget(Mithravo(search: _Search(), locator: _Denied()));
    await tap(tester, 'Any date');
    await tester.ensureVisible(find.textContaining('Use '));
    await tester.tap(find.textContaining('Use '));
    await tester.pumpAndSettle();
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
    await tap(tester, '5 km · No limit');
    await tester.enterText(find.byType(TextField), '0');
    await tap(tester, 'Apply filters');
    expect(find.textContaining('above ₹0'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '2000');
    await tap(tester, 'Apply filters');
    await tap(tester, 'Solo');
    await tap(tester, 'Find photographers');
    expect(find.textContaining('Check your connection'), findsOneWidget);
    search.offline = false;
    await tap(tester, 'Try again');
    expect(search.requests, hasLength(2));
    expect(search.requests.last.budgetPaise, 200000);
    expect(search.requests.last.style, 'solo');
    await tap(tester, 'Reset filters');
    expect(find.text('5 km · No limit'), findsOneWidget);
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
      await tap(tester, '5 km · No limit');
      await tester.ensureVisible(find.byTooltip('Increase by one kilometre'));
      await tester.tap(find.byTooltip('Increase by one kilometre'));
      await tester.pumpAndSettle();
      await tap(tester, 'Apply filters');
      await tap(tester, 'Find photographers');
      expect(search.requests.single.radiusKm, 6);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('opening a result retries and then shows fresh terms', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final search = _Search()
      ..offers = [_anu(180000)]
      ..detailsIssue = SearchIssue.connection;
    await tester.pumpWidget(Mithravo(search: search, locator: _Denied()));
    await tap(tester, 'Find photographers');
    await tap(tester, 'See Anu’s times');
    expect(find.text('₹1,800 total'), findsOneWidget);
    expect(find.textContaining('Check your connection'), findsOneWidget);
    search.detailsIssue = null;
    await tap(tester, 'Try again');
    expect(find.text('₹1,900 total'), findsOneWidget);
    expect(find.text('Sun, 3 Jan 2027'), findsOneWidget);
    expect(find.text('4:00 PM, 5:00 PM'), findsOneWidget);
    expect(find.textContaining('Speaks Telugu, English'), findsOneWidget);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  });

  testWidgets('a withdrawn session leaves the results on any way back', (
    tester,
  ) async {
    for (final back in ['Back to results', null]) {
      final search = _Search()
        ..offers = [_anu(180000)]
        ..detailsIssue = SearchIssue.withdrawn;
      await tester.pumpWidget(
        Mithravo(key: UniqueKey(), search: search, locator: _Denied()),
      );
      await tap(tester, 'Find photographers');
      await tap(tester, 'See Anu’s times');
      expect(find.textContaining('no longer available'), findsOneWidget);
      if (back != null) {
        await tap(tester, back);
      } else {
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      expect(find.text('Anu'), findsNothing);
      expect(find.text('No matching sessions'), findsOneWidget);
    }
  });

  testWidgets('details fit a compact screen at double text size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final search = _Search()..offers = [_anu(180000)];
    await tester.pumpWidget(Mithravo(search: search, locator: _Denied()));
    await tap(tester, 'Find photographers');
    await tap(tester, 'See Anu’s times');
    await tester.ensureVisible(find.textContaining('Booking isn’t open'));
    expect(tester.takeException(), isNull);
  });
}
