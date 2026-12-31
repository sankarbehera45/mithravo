import '../../../../core/view_model.dart';
import '../../../location/domain/locality.dart';
import '../../domain/application.dart';

/// Every answer in the form. The name also identifies its error message.
enum Answer {
  kind,
  businessName,
  performerName,
  about,
  languages,
  experienceYears,
  area,
  travelLimitKm,
  style,
  totalRupees,
  durationMinutes,
  deliveryDays,
  inclusions,
  exclusions,
}

enum ApplicationStep {
  profile('About you'),
  package('Your first package'),
  review('Check and send');

  const ApplicationStep(this.title);
  final String title;
}

class ApplicationViewModel extends ViewModel {
  ApplicationViewModel(this._gateway);
  final ApplicationGateway _gateway;

  final _answers = <Answer, Object?>{};
  final _errors = <Answer, String>{};
  final _agreed = <Consent>{};
  ProviderApplication? _saved;
  ApplicationStep _step = ApplicationStep.profile;
  ApplicationIssue? _issue;
  bool _busy = false;
  bool _dirty = false;

  bool get loaded => _saved != null;
  bool get busy => _busy;
  bool get dirty => _dirty;
  ApplicationStep get step => _step;
  ApplicationIssue? get issue => _issue;
  ApplicationState get state => _saved?.state ?? ApplicationState.none;
  String? get feedback => _saved?.feedback;
  bool get phoneVerified => _saved?.phoneVerified ?? false;
  bool get emailVerified => _saved?.emailVerified ?? false;
  Set<Consent> get agreed => Set.unmodifiable(_agreed);
  bool get canSubmit =>
      phoneVerified &&
      emailVerified &&
      _agreed.length == Consent.values.length &&
      !_busy;

  String text(Answer answer) => _answers[answer]?.toString() ?? '';
  T? choice<T>(Answer answer) => _answers[answer] as T?;
  List<String> get languages =>
      _answers[Answer.languages] as List<String>? ?? const [];
  bool get isBusiness => _answers[Answer.kind] == ProviderKind.business;
  String? error(Answer answer) => _errors[answer];

  void set(Answer answer, Object? value) => update(() {
    _answers[answer] = value;
    _errors.remove(answer);
    _dirty = true;
  });

  void toggleLanguage(String name) => set(
    Answer.languages,
    languages.contains(name)
        ? [...languages.where((other) => other != name)]
        : [...languages, name],
  );

  void toggleConsent(Consent consent) => update(() {
    if (!_agreed.remove(consent)) _agreed.add(consent);
  });

  Future<void> load() => _run(() async => _accept(await _gateway.load()));

  /// Checks this step, saves the draft and moves on.
  Future<void> next() async {
    if (!_check(_step)) return;
    if (await save()) {
      update(() => _step = ApplicationStep.values[_step.index + 1]);
    }
  }

  void back() => update(() {
    _step = ApplicationStep.values[_step.index - 1];
    _issue = null;
  });

  void edit(ApplicationStep step) => update(() => _step = step);

  /// Saves unfinished answers too. Returns whether they are safe on the server.
  Future<bool> save() async {
    // Unfinished is fine for a draft, but an impossible value is not.
    if (!_check(_step, allowEmpty: true)) return false;
    return _run(() async {
      final saved = await _gateway.save(draft);
      update(() {
        _saved = saved;
        _dirty = false;
      });
    });
  }

  Future<void> submit() async {
    if (!canSubmit) return;
    for (final step in [ApplicationStep.profile, ApplicationStep.package]) {
      if (!_check(step)) {
        update(() => _step = step);
        return;
      }
    }
    await _run(() async => _accept(await _gateway.submit(draft, {..._agreed})));
  }

  Future<void> withdraw() =>
      _run(() async => _accept(await _gateway.withdraw()));

  Future<void> revise() => _run(() async => _accept(await _gateway.revise()));

  ApplicationDraft get draft {
    final rupees = _number(Answer.totalRupees);
    return ApplicationDraft(
      kind: choice(Answer.kind),
      businessName: isBusiness ? text(Answer.businessName).trim() : '',
      performerName: text(Answer.performerName).trim(),
      about: text(Answer.about).trim(),
      languages: languages,
      experienceYears: _number(Answer.experienceYears),
      area: choice<Locality>(Answer.area),
      travelLimitKm: _number(Answer.travelLimitKm),
      style: choice(Answer.style),
      totalPaise: rupees == null ? null : rupees * 100,
      durationMinutes: _number(Answer.durationMinutes),
      deliveryDays: _number(Answer.deliveryDays),
      inclusions: text(Answer.inclusions).trim(),
      exclusions: text(Answer.exclusions).trim(),
    );
  }

  int? _number(Answer answer) => int.tryParse(text(answer).trim());

  void _accept(ProviderApplication saved) => update(() {
    _saved = saved;
    _dirty = false;
    _errors.clear();
    _agreed.clear();
    _step = ApplicationStep.profile;
    final draft = saved.draft;
    _answers
      ..clear()
      ..addAll({
        Answer.kind: draft.kind ?? ProviderKind.individual,
        Answer.businessName: draft.businessName,
        Answer.performerName: draft.performerName,
        Answer.about: draft.about,
        Answer.languages: draft.languages,
        Answer.experienceYears: draft.experienceYears,
        Answer.area: draft.area,
        Answer.travelLimitKm: draft.travelLimitKm,
        Answer.style: draft.style,
        Answer.totalRupees: draft.totalPaise == null
            ? null
            : draft.totalPaise! ~/ 100,
        Answer.durationMinutes: draft.durationMinutes,
        Answer.deliveryDays: draft.deliveryDays,
        Answer.inclusions: draft.inclusions,
        Answer.exclusions: draft.exclusions,
      });
  });

  // The server applies the same limits again. These explain them in place.
  bool _check(ApplicationStep step, {bool allowEmpty = false}) {
    final found = <Answer, String>{};
    void words(Answer answer, String message) {
      if (text(answer).trim().isEmpty && !allowEmpty) found[answer] = message;
    }

    void whole(Answer answer, int min, int max, String message) {
      if (allowEmpty && text(answer).trim().isEmpty) return;
      final value = _number(answer);
      if (value == null || value < min || value > max) found[answer] = message;
    }

    void chosen(Answer answer, String message) {
      if (_answers[answer] == null && !allowEmpty) found[answer] = message;
    }

    switch (step) {
      case ApplicationStep.profile:
        if (isBusiness) words(Answer.businessName, 'Enter the business name.');
        words(Answer.performerName, 'Enter the photographer’s name.');
        words(Answer.about, 'Tell customers a little about how you work.');
        if (languages.isEmpty && !allowEmpty) {
          found[Answer.languages] = 'Choose at least one language.';
        }
        whole(Answer.experienceYears, 0, 60, 'Enter years from 0 to 60.');
        chosen(Answer.area, 'Choose the area you’ll work from.');
        whole(Answer.travelLimitKm, 1, 50, 'Enter a distance from 1 to 50 km.');
      case ApplicationStep.package:
        chosen(Answer.style, 'Choose one style for this package.');
        whole(
          Answer.totalRupees,
          1,
          1000000,
          'Enter a price from ₹1 to ₹10,00,000.',
        );
        whole(Answer.durationMinutes, 15, 480, 'Enter 15 to 480 minutes.');
        whole(Answer.deliveryDays, 1, 60, 'Enter 1 to 60 days.');
        words(Answer.inclusions, 'Say what the customer receives.');
        words(Answer.exclusions, 'Say what costs extra or isn’t included.');
      case ApplicationStep.review:
        break;
    }
    update(() {
      _errors
        ..clear()
        ..addAll(found);
    });
    return found.isEmpty;
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (_busy) return false;
    update(() {
      _busy = true;
      _issue = null;
    });
    try {
      await action();
      return true;
    } on ApplicationIssue catch (issue) {
      update(() => _issue = issue);
      return false;
    } finally {
      update(() => _busy = false);
    }
  }
}
