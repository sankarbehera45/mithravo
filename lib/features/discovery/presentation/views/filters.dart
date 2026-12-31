import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
// SANKAR BEHERA
typedef SearchLimits = ({
  int radiusKm,
  int? budgetPaise,
  Map<String, Object> preferences,
});

class SearchFilters extends StatefulWidget {
  const SearchFilters(this.radiusKm, this.paise, this.preferences, {super.key});
  final int radiusKm;
  final int? paise;
  final Map<String, Object> preferences;
  @override
  State<SearchFilters> createState() => _SearchFiltersState();
}

class _SearchFiltersState extends State<SearchFilters> {
  late final preferences = {...widget.preferences};
  Widget filter(String key, String title, List<Object> values) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title),
      Wrap(
        spacing: Space.sm,
        children: [
          for (final value in values)
            FilterChip(
              label: Text(value is int ? '$value+' : '$value'),
              selected: preferences[key] == value,
              onSelected: (selected) => setState(() {
                if (selected) {
                  preferences[key] = value;
                } else {
                  preferences.remove(key);
                }
              }),
            ),
        ],
      ),
    ],
  );
  late int km = widget.radiusKm;
  late final _controller = TextEditingController(
    text: widget.paise == null ? '' : (widget.paise! ~/ 100).toString(),
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() {
    final rupees = int.tryParse(_controller.text);
    if (_controller.text.isNotEmpty && (rupees == null || rupees <= 0)) {
      setState(() => _error = 'Enter an amount above ₹0.');
    } else {
      Navigator.pop(context, (
        radiusKm: km,
        preferences: preferences,
        budgetPaise: rupees == null ? null : rupees * 100,
      ));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Distance from the area centre'),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            tooltip: 'Reduce by one kilometre',
            icon: const Icon(Icons.remove),
            onPressed: km == 1 ? null : () => setState(() => km--),
          ),
          Flexible(
            child: Text(
              '$km km',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          IconButton(
            tooltip: 'Increase by one kilometre',
            icon: const Icon(Icons.add),
            onPressed: km == 50 ? null : () => setState(() => km++),
          ),
        ],
      ),
      Slider(
        min: 1,
        max: 50,
        divisions: 49,
        value: km.toDouble(),
        semanticFormatterCallback: (v) => '${v.round()} kilometres',
        onChanged: (v) => setState(() => km = v.round()),
      ),
      const SizedBox(height: Space.lg),
      TextField(
        controller: _controller,
        onChanged: (_) => setState(() => _error = null),
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(9),
        ],
        decoration: InputDecoration(
          prefixText: '₹ ',
          errorText: _error,
          labelText: 'Maximum total (optional)',
          hintText: 'No limit',
          suffixIcon: _controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear budget',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    _controller.clear();
                    _error = null;
                  }),
                ),
          helperText: 'Includes provider travel',
        ),
        onSubmitted: (_) => _apply(),
      ),
      const SizedBox(height: Space.lg),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: const Text('More filters'),
        initiallyExpanded: preferences.isNotEmpty,
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          filter('period', 'Time in India', ['Morning', 'Afternoon']),
          filter('experience', 'Years of experience', [1, 3, 5, 10]),
          filter('rating', 'Verified rating', [3, 4, 5]),
          TextFormField(
            initialValue: preferences['language'] as String?,
            maxLength: 40,
            decoration: const InputDecoration(labelText: 'Language'),
            onChanged: (v) {
              if (v.trim().isEmpty) {
                preferences.remove('language');
              } else {
                preferences['language'] = v.trim();
              }
            },
          ),
          CheckboxListTile(
            title: const Text('With portfolio photos'),
            value: preferences['portfolio'] == true,
            onChanged: (value) => setState(() {
              if (value == true) {
                preferences['portfolio'] = true;
              } else {
                preferences.remove('portfolio');
              }
            }),
          ),
          const Text(
            'Only identity-checked and approved photographers appear.',
          ),
        ],
      ),
      const SizedBox(height: Space.md),
      PrimaryAction('Apply filters', onPressed: _apply),
    ],
  );
}
