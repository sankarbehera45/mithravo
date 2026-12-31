import 'package:material_ui/material_ui.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/controls.dart';
import '../domain/locality.dart';

class LocationEditor extends StatefulWidget {
  const LocationEditor(this.locator, {super.key});
  final AreaLocator locator;

  @override
  State<LocationEditor> createState() => _LocationEditorState();
}

class _LocationEditorState extends State<LocationEditor> {
  var _query = '';
  var _locating = false;
  String? _message;
  Locality? _suggestion;

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _message = null;
      _suggestion = null;
    });
    try {
      final area = await widget.locator.suggest();
      if (mounted) setState(() => _suggestion = area);
    } on LocationIssue catch (issue) {
      if (mounted) {
        setState(
          () => _message = switch (issue) {
            LocationIssue.denied => 'Location access is off. Choose an area below or allow access in Settings.',
            LocationIssue.unavailable =>
              'We couldn’t get a reliable location. Choose an area below.',
            LocationIssue.outside => 'You seem to be outside the pilot area. You can still plan a visit.',
          },
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final matches = Locality.values.where((area) => area.matches(_query));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SearchField(
          label: 'Search Hyderabad areas',
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: Space.sm),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _locating ? null : _locate,
            icon: const Icon(Icons.my_location),
            label: Text(
              _locating ? 'Finding your area…' : 'Use current location',
            ),
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            _message ?? 'Your coordinates stay on this device. Only the area you choose is shared.',
          ),
        ),
        if (_suggestion case final area?) ...[
          const SizedBox(height: Space.md),
          PrimaryAction(
            'Use ${area.label}',
            onPressed: () => Navigator.pop(context, area),
          ),
        ],
        const SizedBox(height: Space.lg),
        if (matches.isEmpty)
          const Text('Outside our pilot area. Try Gachibowli or Madhapur.')
        else
          for (final area in matches) ...[
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(area.label),
              subtitle: const Text('Hyderabad'),
              trailing: const Icon(Icons.arrow_forward),
              onTap: () => Navigator.pop(context, area),
            ),
          ],
      ],
    );
  }
}
