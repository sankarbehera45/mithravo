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
      _Entry.number(
        model,
        Answer.travelLimitKm,
        'Furthest you’ll travel, in km',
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
        help: 'Include your travel. This is all the customer pays.',
      ),
      _Entry.number(model, Answer.durationMinutes, 'Session length in minutes'),
      _Entry.number(model, Answer.deliveryDays, 'Days to deliver the photos'),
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
        const Text(
          'Choose “Save and finish later” to do this from your account.',
        ),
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

  @override
  Widget build(BuildContext context) {
    final draft = model.draft;
    final type = Theme.of(context).textTheme;
    final years = draft.experienceYears;
    Widget section(String title, ApplicationStep step, List<String> lines) =>
        Padding(
          padding: const EdgeInsets.only(bottom: Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: type.titleMedium),
              for (final line in lines)
                Padding(
                  padding: const EdgeInsets.only(top: Space.xs),
                  child: Text(line, style: type.bodyLarge),
                ),
              if (onEdit case final edit?)
                TextButton(
                  onPressed: model.busy ? null : () => edit(step),
                  child: Text(
                    step == ApplicationStep.profile
                        ? 'Edit profile'
                        : 'Edit package',
                  ),
                )
              else
                const SizedBox(height: Space.lg),
              const Divider(),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section(draft.performerName, ApplicationStep.profile, [
          if (draft.businessName.isNotEmpty) draft.businessName,
          draft.about,
          'Speaks ${draft.languages.join(', ')}',
          '$years ${years == 1 ? 'year' : 'years'} of experience',
          'Travels up to ${draft.travelLimitKm} km '
              'from ${draft.area?.label ?? ''}',
        ]),
        section(
          '${photography.styles[draft.style] ?? draft.style} portraits · '
          '${price(draft.totalPaise ?? 0)}',
          ApplicationStep.package,
          [
            '${draft.durationMinutes} min, photos within '
                '${draft.deliveryDays} '
                '${draft.deliveryDays == 1 ? 'day' : 'days'}',
            draft.inclusions,
            'Not included: ${draft.exclusions}',
          ],
        ),
      ],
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
