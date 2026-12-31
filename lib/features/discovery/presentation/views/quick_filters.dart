import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/search.dart';

class StylePicker extends StatelessWidget {
  const StylePicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final values = [null, ...photography.styles.keys];
    String label(String? value) => photography.styles[value] ?? 'Any';
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth / values.length;
        if (width < MediaQuery.textScalerOf(context).scale(102)) {
          return Choices<String?>(
            values: values,
            selected: selected,
            label: label,
            onChanged: onChanged,
          );
        }
        const shape = BorderRadius.all(Radius.circular(Space.radius));
        return DecoratedBox(
          decoration: const BoxDecoration(
            color: Brand.wash,
            borderRadius: shape,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedAlign(
                  duration: motion(context),
                  curve: Curves.easeOutCubic,
                  alignment: AlignmentDirectional(
                    -1 + 2 * values.indexOf(selected) / (values.length - 1),
                    0,
                  ),
                  child: FractionallySizedBox(
                    widthFactor: 1 / values.length,
                    heightFactor: 1,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        color: Brand.teal,
                        borderRadius: shape,
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final value in values)
                    Expanded(
                      child: Semantics(
                        selected: value == selected,
                        button: true,
                        child: InkWell(
                          borderRadius: shape,
                          onTap: () {
                            if (value == selected) return;
                            HapticFeedback.selectionClick();
                            onChanged(value);
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: Space.target,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  switch (value) {
                                    'solo' => Icons.person_outline,
                                    'couple' => Icons.people_outline,
                                    _ => Icons.grid_view_rounded,
                                  },
                                  size: Space.edge,
                                  color: value == selected
                                      ? Colors.white
                                      : Brand.deep,
                                ),
                                const SizedBox(width: Space.xs),
                                Flexible(
                                  child: Text(
                                    label(value),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          color: value == selected
                                              ? Colors.white
                                              : Brand.deep,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
