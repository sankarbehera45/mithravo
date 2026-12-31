import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:mithravo/core/theme/brand.dart';
import 'package:mithravo/features/location/domain/locality.dart';
import 'package:mithravo/features/provider/data/firebase_applications.dart';
import 'package:mithravo/features/provider/domain/application.dart';
import 'package:mithravo/features/provider/presentation/view_models/application_view_model.dart';
import 'package:mithravo/features/provider/presentation/views/application_page.dart';

class _Gateway implements ApplicationGateway {
  ApplicationState state = ApplicationState.none;
  ApplicationDraft draft = const ApplicationDraft();
  bool verified = true;
  ApplicationIssue? issue;
  int saves = 0;
  Set<Consent>? agreed;

  Future<ProviderApplication> _reply() async {
    if (issue case final issue?) throw issue;
    return ProviderApplication(
      state: state,
      draft: draft,
      phoneVerified: true,
      emailVerified: verified,
    );
  }

  @override
  Future<ProviderApplication> load() => _reply();

  @override
  Future<ProviderApplication> save(ApplicationDraft next) {
    if (issue == null) {
      saves++;
      draft = next;
      state = ApplicationState.draft;
    }
    return _reply();
  }

  @override
  Future<ProviderApplication> submit(ApplicationDraft next, Set<Consent> yes) {
    draft = next;
    agreed = yes;
    state = ApplicationState.submitted;
    return _reply();
  }

  @override
  Future<ProviderApplication> withdraw() {
    state = ApplicationState.draft;
    return _reply();
  }
}

const _complete = ApplicationDraft(
  kind: ProviderKind.individual,
  performerName: 'Meera',
  about: 'Quiet outdoor portraits.',
  languages: ['Telugu'],
  experienceYears: 0,
  area: Locality.gachibowli,
  travelLimitKm: 5,
  style: 'solo',
  totalPaise: 180000,
  durationMinutes: 45,
  deliveryDays: 3,
  inclusions: '12 edited portraits',
  exclusions: 'Prints',
);

Future<void> _open(WidgetTester tester, _Gateway gateway) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: Brand.light,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => ApplicationPage(gateway)),
          ),
          child: const Text('Open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, Answer answer, String value) async {
  await tester.ensureVisible(find.byKey(ValueKey(answer)));
  await tester.enterText(find.byKey(ValueKey(answer)), value);
  await tester.pumpAndSettle();
}

void main() {
  test('the request carries the token and every answer comes back', () async {
    final api = FirebaseApplications(
      Uri.https('example.invalid', '/application'),
      () async => 'proof',
      send: (uri, {headers, body, encoding}) async {
        expect(headers!['Authorization'], 'Bearer proof');
        final sent = jsonDecode(body! as String) as Map<String, dynamic>;
        expect(sent['agreed'], ['adult', 'checks', 'rights']);
        return http.Response(
          jsonEncode({
            'state': 'submitted',
            'draft': sent['draft'],
            'phoneVerified': true,
            'emailVerified': true,
          }),
          200,
        );
      },
    );
    final reply = await api.submit(_complete, {...Consent.values});
    expect(reply.state, ApplicationState.submitted);
    expect(encodeDraft(reply.draft), encodeDraft(_complete));
  });

  test('refusals keep their meaning and unknown replies are not success', () async {
    for (final (status, content, issue) in [
      (400, '', ApplicationIssue.input),
      (401, '', ApplicationIssue.signedOut),
      (403, '', ApplicationIssue.requirements),
      (409, '', ApplicationIssue.conflict),
      (503, '', ApplicationIssue.unavailable),
      (200, '{}', ApplicationIssue.unavailable),
      (
        200,
        '{"state":"new","draft":{},"phoneVerified":true,"emailVerified":true}',
        ApplicationIssue.unavailable,
      ),
    ]) {
      final api = FirebaseApplications(
        Uri.https('example.invalid'),
        () async => 'proof',
        send: (uri, {headers, body, encoding}) async =>
            http.Response(content, status),
      );
      await expectLater(api.load(), throwsA(issue));
    }
    await expectLater(
      FirebaseApplications(
        Uri.https('example.invalid'),
        () async => null,
      ).load(),
      throwsA(ApplicationIssue.signedOut),
    );
  });

  test('a failed save keeps the step and the answers', () async {
    final gateway = _Gateway()..draft = _complete;
    final model = ApplicationViewModel(gateway);
    await model.load();
    model.set(Answer.performerName, 'Meera K');
    gateway.issue = ApplicationIssue.connection;
    await model.next();
    expect(model.step, ApplicationStep.profile);
    expect(model.issue, ApplicationIssue.connection);
    expect((model.dirty, model.text(Answer.performerName)), (true, 'Meera K'));
    gateway.issue = null;
    await model.next();
    expect(model.step, ApplicationStep.package);
    expect((model.dirty, gateway.draft.performerName), (false, 'Meera K'));
    model.set(Answer.durationMinutes, '5');
    expect(await model.save(), isFalse);
    expect(model.error(Answer.durationMinutes), isNotNull);
    model.set(Answer.durationMinutes, '');
    expect(await model.save(), isTrue);
    expect(gateway.draft.durationMinutes, isNull);
  });

  testWidgets('a photographer completes, sends and takes back a sign-up', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final gateway = _Gateway();
    await _open(tester, gateway);
    await _tap(tester, 'Save and continue');
    expect(find.text('Enter the photographer’s name.'), findsOneWidget);
    expect(gateway.saves, 0);
    await _tap(tester, 'Business');
    await _type(tester, Answer.businessName, 'Lake Studio');
    await _type(tester, Answer.performerName, 'Meera');
    await _type(tester, Answer.about, 'Quiet outdoor portraits.');
    await _tap(tester, 'Telugu');
    await _type(tester, Answer.experienceYears, '1');
    await _tap(tester, 'Gachibowli');
    await _type(tester, Answer.travelLimitKm, '5');
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await _tap(tester, 'Save and continue');
    expect(find.text('Step 2 of 3'), findsOneWidget);
    await _tap(tester, 'Solo');
    await _type(tester, Answer.totalRupees, '1800');
    await _type(tester, Answer.durationMinutes, '45');
    await _type(tester, Answer.deliveryDays, '3');
    await _type(tester, Answer.inclusions, '12 edited portraits');
    await _type(tester, Answer.exclusions, 'Prints');
    await _tap(tester, 'Save and continue');
    expect(find.text('Solo portraits · ₹1,800'), findsOneWidget);
    expect(find.text('Lake Studio'), findsOneWidget);
    await _tap(tester, 'Send for review');
    expect(gateway.state, ApplicationState.draft);
    for (final consent in Consent.values) {
      await _tap(tester, consent.statement);
    }
    await _tap(tester, 'Send for review');
    expect(find.text('Sent for review'), findsOneWidget);
    expect(find.textContaining('can’t see your profile yet'), findsOneWidget);
    expect(gateway.agreed, hasLength(3));
    expect(gateway.draft.totalPaise, 180000);
    await _tap(tester, 'Take back and make changes');
    expect(find.text('Step 1 of 3'), findsOneWidget);
    expect(find.text('Meera'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('missing email blocks sending but the draft can be kept', (
    tester,
  ) async {
    final gateway = _Gateway()
      ..draft = _complete
      ..verified = false;
    await _open(tester, gateway);
    await _tap(tester, 'Save and continue');
    await _tap(tester, 'Save and continue');
    expect(find.textContaining('Add Google to confirm'), findsOneWidget);
    for (final consent in Consent.values) {
      await _tap(tester, consent.statement);
    }
    await _tap(tester, 'Send for review');
    expect(gateway.state, ApplicationState.draft);
    await _tap(tester, 'Save and finish later');
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('leaving with changes asks first and back returns a step', (
    tester,
  ) async {
    final gateway = _Gateway()..draft = _complete;
    await _open(tester, gateway);
    await _tap(tester, 'Save and continue');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3'), findsOneWidget);
    await _type(tester, Answer.performerName, 'Someone else');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tap(tester, 'Keep editing');
    expect(find.text('Someone else'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tap(tester, 'Leave');
    expect(find.text('Open'), findsOneWidget);
    expect(gateway.draft.performerName, 'Meera');
  });

  testWidgets('an unopened application offers retry and fits large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final gateway = _Gateway()
      ..draft = _complete
      ..issue = ApplicationIssue.connection;
    await _open(tester, gateway);
    gateway.issue = null;
    await _tap(tester, 'Try again');
    await _tap(tester, 'Save and continue');
    await _tap(tester, 'Save and continue');
    await tester.ensureVisible(find.text('Send for review'));
    expect(tester.takeException(), isNull);
  });
}
