import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mithravo/app/mithravo.dart';
import 'package:mithravo/features/account/domain/account.dart';
import 'package:mithravo/features/discovery/domain/search.dart';
import 'package:mithravo/features/location/domain/locality.dart';
import 'package:mithravo/features/marketplace/domain/market.dart';
import 'package:mithravo/features/marketplace/presentation/live_page.dart';

final _start = DateTime.utc(2027, 1, 2, 10, 30);
final _offer = Offer(
  id: 'anu',
  name: 'Anu',
  style: 'solo',
  distanceM: 1200,
  totalPaise: 180000,
  durationMinutes: 45,
  inclusions: '12 edited portraits',
  exclusions: 'Prints',
  deliveryDays: 3,
  nextStart: _start,
);

class _Search implements OfferSearch {
  @override
  Future<SearchPage> find(Criteria criteria, {Cursor? after}) async =>
      (items: [_offer], after: null);
  @override
  Future<OfferDetails> details(Criteria criteria, String id) async =>
      OfferDetails(
        offer: _offer,
        openings: [_start, _start.add(const Duration(days: 1))],
      );
}

class _Locator implements AreaLocator {
  @override
  Future<Locality> suggest() async => Locality.gachibowli;
}

class _Account implements AccountGateway {
  _Account(this.current);
  @override
  Member? current;
  @override
  Stream<Member?> get changes => const Stream.empty();
  @override
  Future<String?> sendCode(String phone) async => 'x';
  @override
  Future<void> confirmCode(String challenge, String code) async {}
  @override
  Future<void> continueWithGoogle() async {}
  @override
  Future<void> signOut() async => current = null;
  @override
  Future<String?> idToken() async => 'proof';
}

class _Market implements Market {
  String state = 'pending', role = 'customer';
  String? failure;
  RecordData? payment, listing;
  final calls = <(String, RecordData)>[];
  final messages = <RecordData>[];

  RecordData get booking => {
    'id': 'b1',
    'role': role,
    'state': state,
    'start': _start.millisecondsSinceEpoch,
    'deadline': _start.millisecondsSinceEpoch,
    'due': _start.millisecondsSinceEpoch,
    'reviewed': false,
    'replacement': false,
    'blocked': false,
    'area': 'gachibowli',
    'category': 'photography',
    'offerId': 'anu',
    'terms': agreedTerms(_offer),
    'messages': messages,
    'payBy': _start.millisecondsSinceEpoch,
    'payment': payment,
    if (role == 'provider')
      'earning': {'fee': 9000, 'payout': 171000, 'percent': 5},
  };

  @override
  Future<RecordData> call(String action, [RecordData fields = const {}]) async {
    if (!['dashboard', 'thread'].contains(action)) {
      calls.add((action, fields));
      if (failure case final failure?) throw MarketError(failure);
    }
    switch (action) {
      case 'dashboard':
        return {
          'operator': false,
          'suspended': false,
          'listing': listing,
          'bookings': [booking],
        };
      case 'thread':
        return booking;
      case 'request':
        return {'id': 'b1'};
      case 'accept':
        state = 'accepted';
      case 'pay':
        state = 'confirmed';
        payment = {'state': 'held', 'amount': 180000, 'at': 0};
      case 'message':
        messages.add({'author': role, 'body': fields['body'], 'at': 0});
    }
    return {};
  }
}

const _member = Member(name: 'Asha', phone: '+919800000000');

Future<void> _open(
  WidgetTester tester,
  _Market market, {
  Member? member = _member,
}) async {
  await tester.pumpWidget(
    Mithravo(
      search: _Search(),
      locator: _Locator(),
      account: _Account(member),
      market: market,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a request says what is missing, then sends the agreed terms', (
    tester,
  ) async {
    final market = _Market();
    await _open(tester, market);
    await _tap(tester, 'Find photographers');
    await _tap(tester, 'See Anu’s times');
    await _tap(tester, 'Request a session');
    await _tap(tester, 'Send request');
    expect(find.text('Choose a time first.'), findsOneWidget);
    await tester.tap(find.byType(ChoiceChip).first);
    await _tap(tester, 'Send request');
    expect(find.textContaining('Tick the box'), findsOneWidget);
    expect(market.calls, isEmpty);
    await tester.ensureVisible(find.byType(CheckboxListTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckboxListTile).first);
    await _tap(tester, 'Send request');
    final (action, sent) = market.calls.single;
    expect(action, 'request');
    expect(sent['start'], _start.millisecondsSinceEpoch);
    expect(sent['terms'], agreedTerms(_offer));
    expect(sent['attribution'], false);
    expect(find.text('Awaiting response'), findsOneWidget);
  });

  testWidgets(
    'a photographer accepts and a failed message can be resent once',
    (tester) async {
      final market = _Market()..role = 'provider';
      await _open(tester, market);
      await _tap(tester, 'Offer services');
      expect(find.text('Needs you'), findsOneWidget);
      await _tap(tester, 'Awaiting response');
      await _tap(tester, 'Accept request');
      await tester.tap(find.text('Accept request').last);
      await tester.pumpAndSettle();
      expect(find.text('Waiting for payment'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('You receive ₹1,710'), findsOneWidget);
      await market.call('pay');
      await tester.tap(find.byTooltip('Refresh'));
      await tester.pumpAndSettle();
      expect(find.text('Confirmed'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Meet at the gate');
      market.failure = 'No connection';
      await tester.tap(find.byTooltip('Send message'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Meet at the gate'), findsOneWidget);
      market.failure = null;
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      final sent = market.calls.where((call) => call.$1 == 'message').toList();
      expect(sent, hasLength(2));
      expect(sent[0].$2['retry'], sent[1].$2['retry']);
      expect(find.textContaining('Meet at the gate'), findsOneWidget);
    },
  );

  testWidgets('a customer sees the terms before paying and can say not now', (
    tester,
  ) async {
    final market = _Market()..state = 'accepted';
    await _open(tester, market);
    await _tap(tester, 'Bookings');
    await _tap(tester, 'Waiting for payment');
    await _tap(tester, 'Pay ₹1,800');
    expect(find.text('Full refund'), findsOneWidget);
    await _tap(tester, 'Not now');
    expect(market.calls, isEmpty);
    await _tap(tester, 'Pay ₹1,800');
    await tester.tap(find.widgetWithText(FilledButton, 'Pay ₹1,800').last);
    await tester.pumpAndSettle();
    expect(market.calls.single.$1, 'pay');
    expect(market.calls.single.$2['amount'], 180000);
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.textContaining('held until you confirm'), findsOneWidget);
    expect(find.textContaining('5%'), findsNothing);
  });

  testWidgets('the switch changes tabs, keeps each side apart and fits', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final market = _Market()
      ..role = 'provider'
      ..state = 'confirmed'
      ..payment = {'state': 'held', 'amount': 180000, 'at': 0};
    await _open(tester, market);
    await _tap(tester, 'Bookings');
    expect(find.text('No bookings yet'), findsOneWidget);
    await _tap(tester, 'Offer services');
    expect(find.text('Explore'), findsNothing);
    expect(find.text('Solo portraits'), findsOneWidget);
    await _tap(tester, 'Earnings');
    expect(find.text('₹1,710'), findsWidgets);
    await _tap(tester, 'Availability');
    expect(find.text('Earn from your photography'), findsOneWidget);
    await _tap(tester, 'Account');
    await _tap(tester, 'Book a session');
    expect(find.text('Asha'), findsOneWidget);
    await _tap(tester, 'Explore');
    expect(find.text('Find photographers'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('signed-out bookings lead to sign-in', (tester) async {
    await _open(tester, _Market(), member: null);
    await _tap(tester, 'Bookings');
    expect(find.text('See your sessions here'), findsOneWidget);
    await _tap(tester, 'Sign in');
    expect(find.text('Sign in or create an account'), findsOneWidget);
  });

  testWidgets('deleting an account needs a second yes and explains a refusal', (
    tester,
  ) async {
    final market = _Market()..failure = 'Finish it first.';
    await _open(tester, market);
    await _tap(tester, 'Account');
    await _tap(tester, 'Delete my account');
    await _tap(tester, 'Go back');
    expect(market.calls, isEmpty);
    await _tap(tester, 'Delete my account');
    await tester.tap(find.text('Delete my account').last);
    await tester.pumpAndSettle();
    expect(market.calls.single.$1, 'deleteAccount');
    expect(find.text('Finish it first.'), findsOneWidget);
    expect(find.text('Asha'), findsOneWidget);
  });

  testWidgets('booking screens fit a small phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final market = _Market()
      ..state = 'confirmed'
      ..messages.add({'author': 'provider', 'body': 'Hello', 'at': 0});
    await _open(tester, market);
    await _tap(tester, 'Bookings');
    await _tap(tester, 'Confirmed');
    expect(find.text('Hello'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('a tap made during a background check is not lost', () async {
    final market = _Market();
    final model = LiveModel(market, 'thread', const {'booking': 'b1'});
    await model.load();
    final check = model.refresh();
    expect(await model.load('accept', const {'booking': 'b1'}), isTrue);
    await check;
    expect(model.data!['state'], 'accepted');
    model.dispose();
  });
}
