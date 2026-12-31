import 'package:material_ui/material_ui.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/controls.dart';
import '../domain/market.dart';

import '../../account/domain/account.dart';
import '../../account/presentation/views/phone_form.dart';
import '../../discovery/domain/search.dart';
import '../../provider/domain/application.dart';

class Services extends InheritedWidget {
  const Services({
    super.key,
    this.photos,
    this.applications,
    required this.market,
    required this.operations,
    required this.account,
    required this.search,
    required this.local,
    required super.child,
  });
  final Market market;
  final Market? operations, photos;
  final ApplicationGateway? applications;
  final AccountGateway account;
  final OfferSearch search;
  final bool local;
  static Services? maybe(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Services>();
  static Services of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<Services>()!;
  @override
  bool updateShouldNotify(Services oldWidget) =>
      market != oldWidget.market || account != oldWidget.account;

  Future<bool> verify(BuildContext context) async {
    if (account.current?.phone == null) {
      await editor<void>(
        context,
        'Verify your phone',
        Builder(
          builder: (sheet) =>
              PhoneForm(account, onVerified: () => Navigator.pop(sheet)),
        ),
      );
    }
    return account.current?.phone != null;
  }
}

Future<void> openPage(BuildContext context, Widget page) =>
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));

void notice(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class Section extends StatelessWidget {
  const Section(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.xl, bottom: Space.md),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}

Future<RecordData?> prompt(
  BuildContext context,
  String title, {
  String? label,
  String? hint,
  bool rating = false,
  bool approval = false,
}) {
  var words = '', stars = 0, identity = false, skills = false, distance = '';
  return editor<RecordData>(
    context,
    title,
    StatefulBuilder(
      builder: (sheet, update) {
        final valid =
            (label == null || words.trim().isNotEmpty) &&
            (!rating || stars > 0) &&
            (!approval ||
                (identity && skills && (int.tryParse(distance) ?? -1) >= 0));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hint != null)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.lg),
                child: Text(hint),
              ),
            if (rating)
              Wrap(
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i stars',
                      onPressed: () => update(() => stars = i),
                      icon: Icon(
                        i <= stars ? Icons.star : Icons.star_border,
                        color: Brand.teal,
                      ),
                    ),
                ],
              ),
            if (approval) ...[
              CheckboxListTile(
                title: const Text('Identity checked in person'),
                value: identity,
                onChanged: (v) => update(() => identity = v!),
              ),
              CheckboxListTile(
                title: const Text(
                  'Skills, portfolio rights and package checked',
                ),
                value: skills,
                onChanged: (v) => update(() => skills = v!),
              ),
              TextField(
                key: const ValueKey('metres'),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Distance from area centre (m)',
                ),
                onChanged: (v) => update(() => distance = v),
              ),
              const SizedBox(height: Space.lg),
            ],
            if (label != null)
              TextField(
                maxLength: rating ? 300 : 600,
                minLines: 2,
                maxLines: 5,
                decoration: InputDecoration(labelText: label),
                onChanged: (v) => update(() => words = v),
              ),
            const SizedBox(height: Space.md),
            PrimaryAction(
              title,
              onPressed: valid
                  ? () => Navigator.pop(sheet, <String, dynamic>{
                      if (label != null) 'reason': words.trim(),
                      if (rating) 'rating': stars,
                      if (approval) ...{
                        'identity': identity,
                        'skills': skills,
                        'distanceM': int.parse(distance),
                      },
                    })
                  : null,
            ),
            TextButton(
              onPressed: () => Navigator.pop(sheet),
              child: const Text('Go back'),
            ),
          ],
        );
      },
    ),
  );
}
