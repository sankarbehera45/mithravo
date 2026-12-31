import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
import '../../../discovery/domain/search.dart';
import '../../../location/domain/locality.dart';
import '../../domain/application.dart';
import '../view_models/application_view_model.dart';

const _languages = [
  'Telugu',
  'Hindi',
  'English',
  'Urdu',
  'Tamil',
  'Kannada',
  'Malayalam',
  'Marathi',
  'Bengali',
  'Odia',
];

class ProfileStep extends StatelessWidget {
  const ProfileStep(this.model, {super.key});
  final ApplicationViewModel model;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Intro('Customers see this before they choose a photographer.'),
      _Group(
        'Are you signing up as',
        Choices<ProviderKind>(
          values: ProviderKind.values,
          selected: model.choice(Answer.kind)!,
          label: (kind) => kind.label,
          onChanged: (kind) => model.set(Answer.kind, kind),
        ),
      ),
      if (model.isBusiness)
        _Entry(model, Answer.businessName, 'Business name', max: 80),
      _Entry(
        model,
        Answer.performerName,
        'Photographer’s name',
        help: 'The person who will do the session.',
        max: 80,
      ),
      _Entry(
        model,
        Answer.about,
        'How you work',
        help: 'Customers will read this. Leave out phone numbers and links.',
        max: 400,
        lines: 3,
      ),
      _Group(
        'Languages you speak',
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.xs,
          children: [
            for (final name in {..._languages, ...model.languages})
              FilterChip(
                label: Text(name),
                selected: model.languages.contains(name),
                onSelected: (_) => model.toggleLanguage(name),
              ),
          ],
        ),
        error: model.error(Answer.languages),
      ),
      _Entry.number(model, Answer.experienceYears, 'Years of experience'),
      _Group(
        'Where you’ll work from',
        Choices<Locality?>(
          values: Locality.values,
          selected: model.choice(Answer.area),
          label: (area) => area!.label,
          onChanged: (area) => model.set(Answer.area, area),
        ),
        error: model.error(Answer.area),
      ),
      _NumberChoices(
        model,
        Answer.travelLimitKm,
        'Furthest you’ll travel',
        const [3, 5, 10, 15, 25, 50],
        (km) => '$km km',
      ),
    ],
  );
}

class PackageStep extends StatelessWidget {
  const PackageStep(this.model, {super.key});
  final ApplicationViewModel model;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Intro('Start with one session you’d be happy to do often.'),
      _Group(
        'Portrait style',
        Choices<String?>(
          values: photography.styles.keys.toList(),
          selected: model.choice(Answer.style),
          label: (style) => photography.styles[style]!,
          onChanged: (style) => model.set(Answer.style, style),
        ),
        error: model.error(Answer.style),
      ),
      _Entry.number(
        model,
        Answer.totalRupees,
        'Total price',
        prefix: '₹ ',
        help: 'Include your travel. You receive 95%, and Mithravo keeps 5%.',
      ),
      _NumberChoices(model, Answer.durationMinutes, 'Session length', const [
        30,
        45,
        60,
        90,
        120,
      ], (minutes) => '$minutes min'),
      _NumberChoices(model, Answer.deliveryDays, 'Photos ready within', const [
        1,
        2,
        3,
        5,
        7,
        14,
      ], (days) => days == 1 ? '1 day' : '$days days'),
      _Entry(
        model,
        Answer.inclusions,
        'What the customer gets',
        help: 'For example, 12 edited photos in a private gallery.',
        max: 400,
        lines: 2,
      ),
      _Entry(
        model,
        Answer.exclusions,
        'What isn’t included',
        help: 'For example, prints and venue entry fees.',
        max: 400,
        lines: 2,
      ),
    ],
  );
}

class ReviewStep extends StatelessWidget {
  const ReviewStep(this.model, {super.key});
  final ApplicationViewModel model;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Intro('Check that everything looks right.'),
      ApplicationSummary(model, onEdit: model.edit),
      if (!model.phoneVerified || !model.emailVerified) ...[
        Text(
          [
            'Before you send this:',
            if (!model.phoneVerified) '• Verify your phone',
            if (!model.emailVerified) '• Add Google to confirm your email',
          ].join('\n'),
          style: const TextStyle(
            color: Brand.warning,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: Space.sm),
        const Text('Choose “Save and exit” to do this from your account.'),
        const SizedBox(height: Space.lg),
      ],
      for (final consent in Consent.values)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(consent.statement),
          value: model.agreed.contains(consent),
          onChanged: model.busy ? null : (_) => model.toggleConsent(consent),
        ),
    ],
  );
}

class ApplicationSummary extends StatelessWidget {
  const ApplicationSummary(this.model, {super.key, this.onEdit});
  final ApplicationViewModel model;
  final ValueChanged<ApplicationStep>? onEdit;

  Widget _edit(String label, ApplicationStep step) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton(
      onPressed: model.busy ? null : () => onEdit!(step),
      child: Text(label),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final draft = model.draft;
    final type = Theme.of(context).textTheme;
    final years = draft.experienceYears;
    final days = draft.deliveryDays;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Avatar(draft.performerName, size: 56),
            const SizedBox(width: Space.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(draft.performerName, style: type.titleLarge),
                  if (draft.businessName.isNotEmpty) Text(draft.businessName),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.lg),
        Text(draft.about, style: type.bodyLarge),
        const SizedBox(height: Space.lg),
        Fact(Icons.translate, 'Languages', draft.languages.join(', ')),
        Fact(
          Icons.workspace_premium_outlined,
          'Experience',
          '$years ${years == 1 ? 'year' : 'years'}',
        ),
        Fact(
          Icons.location_on_outlined,
          'Works from ${draft.area?.label ?? ''}',
          'Travels up to ${draft.travelLimitKm} km',
        ),
        if (onEdit != null) _edit('Edit profile', ApplicationStep.profile),
        const Padding(
          padding: EdgeInsets.only(top: Space.sm, bottom: Space.edge),
          child: Divider(),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: Space.md,
          children: [
            Text(
              '${photography.styles[draft.style] ?? draft.style} portraits',
              style: type.titleLarge,
            ),
            Text(
              price(draft.totalPaise ?? 0),
              style: type.titleLarge?.copyWith(color: Brand.teal),
            ),
          ],
        ),
        Text('${draft.durationMinutes} min · Travel included'),
        const SizedBox(height: Space.lg),
        Fact(Icons.photo_library_outlined, 'Customer gets', draft.inclusions),
        Fact(
          Icons.schedule,
          'Photos ready',
          'Within $days ${days == 1 ? 'day' : 'days'}',
        ),
        Fact(Icons.remove_circle_outline, 'Not included', draft.exclusions),
        if (onEdit != null) _edit('Edit package', ApplicationStep.package),
        const Padding(
          padding: EdgeInsets.only(top: Space.sm, bottom: Space.lg),
          child: Divider(),
        ),
      ],
    );
  }
}

/// Shows what has happened and what comes next, without promising a date.
class ReviewStatus extends StatelessWidget {
  const ReviewStatus({super.key, required this.approved});
  final bool approved;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(Space.edge),
      decoration: const BoxDecoration(
        color: Brand.wash,
        borderRadius: BorderRadius.all(Radius.circular(Space.radius)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              approved ? 'You’re approved' : 'Sent for review',
              style: type.titleLarge,
            ),
          ),
          const SizedBox(height: Space.xs),
          Text(
            approved
                ? 'Your profile has passed review.'
                : 'Customers can’t see your profile yet.',
            style: type.bodyLarge,
          ),
          const SizedBox(height: Space.lg),
          const _Stage(Icons.check_circle, 'You sent your application'),
          _Stage(
            approved ? Icons.check_circle : Icons.pending_outlined,
            approved
                ? 'Identity and sample work checked'
                : 'Next: we check your identity and sample work',
          ),
          if (!approved)
            const _Stage(
              Icons.radio_button_unchecked,
              'Then: your profile can go live',
              muted: true,
            ),
        ],
      ),
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage(this.icon, this.label, {this.muted = false});
  final IconData icon;
  final String label;
  final bool muted;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.sm),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: muted ? Brand.muted : Brand.teal),
        const SizedBox(width: Space.md),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: muted ? Brand.muted : Brand.ink),
          ),
        ),
      ],
    ),
  );
}

class _Intro extends StatelessWidget {
  const _Intro(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.xl),
    child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
  );
}

/// Common amounts to tap. An unusual amount saved earlier stays available.
class _NumberChoices extends StatelessWidget {
  const _NumberChoices(
    this.model,
    this.answer,
    this.title,
    this.common,
    this.label,
  );
  final ApplicationViewModel model;
  final Answer answer;
  final String title;
  final List<int> common;
  final String Function(int) label;

  @override
  Widget build(BuildContext context) {
    final selected = model.choice<int>(answer);
    return _Group(
      title,
      Choices<int?>(
        values: {...common, ?selected}.toList()..sort(),
        selected: selected,
        label: (value) => label(value!),
        onChanged: (value) => model.set(answer, value),
      ),
      error: model.error(answer),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.label, this.child, {this.error});
  final String label;
  final Widget child;
  final String? error;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.xl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: Space.sm),
        child,
        if (error case final error?)
          Padding(
            padding: const EdgeInsets.only(top: Space.xs),
            child: Text(error, style: const TextStyle(color: Brand.error)),
          ),
      ],
    ),
  );
}

class _Entry extends StatelessWidget {
  const _Entry(
    this.model,
    this.answer,
    this.label, {
    this.help,
    required this.max,
    this.lines = 1,
  }) : number = false,
       prefix = null;

  const _Entry.number(
    this.model,
    this.answer,
    this.label, {
    this.help,
    this.prefix,
  }) : number = true,
       max = 7,
       lines = 1;

  final ApplicationViewModel model;
  final Answer answer;
  final String label;
  final String? help;
  final String? prefix;
  final int max;
  final int lines;
  final bool number;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.lg),
    child: TextFormField(
      key: ValueKey(answer),
      initialValue: model.text(answer),
      enabled: !model.busy,
      minLines: lines,
      maxLines: lines == 1 ? 1 : lines + 3,
      keyboardType: number
          ? TextInputType.number
          : lines == 1
          ? TextInputType.text
          : TextInputType.multiline,
      textCapitalization: number
          ? TextCapitalization.none
          : lines == 1
          ? TextCapitalization.words
          : TextCapitalization.sentences,
      inputFormatters: [
        if (number) FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(max),
      ],
      decoration: InputDecoration(
        labelText: label,
        helperText: help,
        helperMaxLines: 3,
        prefixText: prefix,
        errorText: model.error(answer),
        errorMaxLines: 3,
      ),
      onChanged: (value) => model.set(answer, value),
    ),
  );
}
