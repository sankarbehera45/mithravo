import '../../location/domain/locality.dart';

enum ApplicationState { none, draft, submitted, approved }

enum ProviderKind {
  individual('Individual'),
  business('Business');

  const ProviderKind(this.label);
  final String label;
}

/// What a photographer tells us before review. Every answer may be missing
/// while the application is a draft.
class ApplicationDraft {
  const ApplicationDraft({
    this.kind,
    this.businessName = '',
    this.performerName = '',
    this.about = '',
    this.languages = const [],
    this.experienceYears,
    this.area,
    this.travelLimitKm,
    this.style,
    this.totalPaise,
    this.durationMinutes,
    this.deliveryDays,
    this.inclusions = '',
    this.exclusions = '',
  });

  final ProviderKind? kind;
  final String businessName;

  /// The person who will actually do the work, also for a business.
  final String performerName;
  final String about;
  final List<String> languages;
  final int? experienceYears;
  final Locality? area;
  final int? travelLimitKm;
  final String? style;
  final int? totalPaise;
  final int? durationMinutes;
  final int? deliveryDays;
  final String inclusions;
  final String exclusions;
}

/// Three separate statements, because each one needs a deliberate yes.
enum Consent {
  adult('I’m 18 or older, and the named photographer will do every session.'),
  checks('Mithravo may check my identity and sample work before approval.'),
  rights('I’ll only show photos I have the right and permission to use.');

  const Consent(this.statement);
  final String statement;
}

class ProviderApplication {
  const ProviderApplication({
    required this.state,
    required this.draft,
    required this.phoneVerified,
    required this.emailVerified,
    this.feedback,
  });
  final ApplicationState state;
  final ApplicationDraft draft;
  final bool phoneVerified;
  final bool emailVerified;

  /// What the reviewer asked to change, when an application came back.
  final String? feedback;
}

enum ApplicationIssue implements Exception {
  signedOut,
  requirements,
  input,
  conflict,
  connection,
  configuration,
  unavailable,
}

abstract interface class ApplicationGateway {
  Future<ProviderApplication> load();
  Future<ProviderApplication> save(ApplicationDraft draft);
  Future<ProviderApplication> submit(
    ApplicationDraft draft,
    Set<Consent> agreed,
  );

  /// Takes a sent application back so that it can be changed.
  Future<ProviderApplication> withdraw();

  /// Opens approved answers for changes. The live listing stays as it is
  /// until the changes are approved.
  Future<ProviderApplication> revise();
}
