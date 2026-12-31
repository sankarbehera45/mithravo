import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';

typedef SearchLimits = ({int radiusKm, int? budgetPaise});

class SearchFilters extends StatefulWidget {
  const SearchFilters(this.radiusKm, this.paise, {super.key});
  final int radiusKm;
  final int? paise;
  @override
  State<SearchFilters> createState() => _SearchFiltersState();
}

class _SearchFiltersState extends State<SearchFilters> {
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
      PrimaryAction('Apply filters', onPressed: _apply),
    ],
  );
}
