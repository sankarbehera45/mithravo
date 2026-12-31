import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';

class RadiusEditor extends StatefulWidget {
  const RadiusEditor(this.initial, {super.key});
  final int initial;
  @override
  State<RadiusEditor> createState() => _RadiusEditorState();
}

class _RadiusEditorState extends State<RadiusEditor> {
  late int km = widget.initial;

  @override
  Widget build(BuildContext context) => Column(
    children: [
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
      const Text(
        'Approximate distance from the area centre. Travel time may vary.',
      ),
      const SizedBox(height: Space.lg),
      PrimaryAction(
        'Apply radius',
        onPressed: () => Navigator.pop(context, km),
      ),
    ],
  );
}

class BudgetEditor extends StatefulWidget {
  const BudgetEditor(this.paise, {super.key});
  final int? paise;
  @override
  State<BudgetEditor> createState() => _BudgetEditorState();
}

class _BudgetEditorState extends State<BudgetEditor> {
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
    if (rupees == null || rupees <= 0) {
      setState(() => _error = 'Enter an amount above ₹0.');
    } else {
      Navigator.pop(context, rupees * 100);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(9),
        ],
        decoration: InputDecoration(
          prefixText: '₹ ',
          errorText: _error,
          labelText: 'Maximum total',
          helperText: 'Includes provider travel',
        ),
        onSubmitted: (_) => _apply(),
      ),
      const SizedBox(height: Space.lg),
      PrimaryAction('Apply budget', onPressed: _apply),
      TextButton(
        onPressed: () => Navigator.pop(context, 0),
        child: const Text('No limit'),
      ),
    ],
  );
}
