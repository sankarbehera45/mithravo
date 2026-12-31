import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../location/domain/locality.dart';
import '../domain/application.dart';

class FirebaseApplications implements ApplicationGateway {
  const FirebaseApplications(
    this.endpoint,
    this.token, {
    this.send = http.post,
  });
  final Uri? endpoint;

  /// Supplies the signed-in person's Firebase ID token, or null.
  final Future<String?> Function() token;
  final Future<http.Response> Function(
    Uri, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  })
  send;

  @override
  Future<ProviderApplication> load() => _post({'action': 'get'});

  @override
  Future<ProviderApplication> save(ApplicationDraft draft) =>
      _post({'action': 'save', 'draft': encodeDraft(draft)});

  @override
  Future<ProviderApplication> submit(
    ApplicationDraft draft,
    Set<Consent> agreed,
  ) => _post({
    'action': 'submit',
    'draft': encodeDraft(draft),
    'agreed': [for (final consent in agreed) consent.name],
  });

  @override
  Future<ProviderApplication> withdraw() => _post({'action': 'withdraw'});

  @override
  Future<ProviderApplication> revise() => _post({'action': 'revise'});

  Future<ProviderApplication> _post(Map<String, Object> body) async {
    final uri = endpoint;
    if (uri == null) throw ApplicationIssue.configuration;
    try {
      final idToken = await token();
      if (idToken == null) throw ApplicationIssue.signedOut;
      final response = await send(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw switch (response.statusCode) {
          400 => ApplicationIssue.input,
          401 => ApplicationIssue.signedOut,
          403 => ApplicationIssue.requirements,
          409 => ApplicationIssue.conflict,
          _ => ApplicationIssue.unavailable,
        };
      }
      return _decode(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } on TimeoutException {
      throw ApplicationIssue.connection;
    } on http.ClientException {
      throw ApplicationIssue.connection;
    } on ApplicationIssue {
      rethrow;
    } on Exception {
      throw ApplicationIssue.unavailable;
    } on ArgumentError {
      throw ApplicationIssue.unavailable;
    } on TypeError {
      throw ApplicationIssue.unavailable;
    }
  }
}

Map<String, Object> encodeDraft(ApplicationDraft draft) => {
  'kind': ?draft.kind?.name,
  'businessName': draft.businessName,
  'performerName': draft.performerName,
  'about': draft.about,
  'languages': draft.languages,
  'experienceYears': ?draft.experienceYears,
  'area': ?draft.area?.name,
  'travelLimitKm': ?draft.travelLimitKm,
  'style': ?draft.style,
  'totalPaise': ?draft.totalPaise,
  'durationMinutes': ?draft.durationMinutes,
  'deliveryDays': ?draft.deliveryDays,
  'inclusions': draft.inclusions,
  'exclusions': draft.exclusions,
};

ProviderApplication _decode(Map<String, dynamic> data) {
  final draft = data['draft'] as Map<String, dynamic>;
  final kind = draft['kind'] as String?;
  return ProviderApplication(
    state: ApplicationState.values.byName(data['state'] as String),
    phoneVerified: data['phoneVerified'] as bool,
    emailVerified: data['emailVerified'] as bool,
    feedback: data['feedback'] as String?,
    draft: ApplicationDraft(
      kind: kind == null ? null : ProviderKind.values.byName(kind),
      businessName: draft['businessName'] as String? ?? '',
      performerName: draft['performerName'] as String? ?? '',
      about: draft['about'] as String? ?? '',
      languages: [
        for (final name in draft['languages'] as List? ?? const [])
          name as String,
      ],
      experienceYears: draft['experienceYears'] as int?,
      // An area that has since closed must be chosen again.
      area: Locality.values.asNameMap()[draft['area']],
      travelLimitKm: draft['travelLimitKm'] as int?,
      style: draft['style'] as String?,
      totalPaise: draft['totalPaise'] as int?,
      durationMinutes: draft['durationMinutes'] as int?,
      deliveryDays: draft['deliveryDays'] as int?,
      inclusions: draft['inclusions'] as String? ?? '',
      exclusions: draft['exclusions'] as String? ?? '',
    ),
  );
}
