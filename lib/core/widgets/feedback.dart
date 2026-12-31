import 'package:material_ui/material_ui.dart';

import '../theme/brand.dart';

class Notice extends StatelessWidget {
  const Notice({
    super.key,
    required this.title,
    required this.detail,
    required this.action,
    required this.onTap,
    this.error = false,
  });
  final String title;
  final String detail;
  final String action;
  final VoidCallback onTap;
  final bool error;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          error ? Icons.cloud_off_outlined : Icons.search_off,
          color: error ? Brand.error : Brand.teal,
          size: Space.xxl,
        ),
        const SizedBox(height: Space.md),
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: Space.sm),
        Text(detail),
        TextButton(onPressed: onTap, child: Text(action)),
      ],
    ),
  );
}

class LoadingRows extends StatelessWidget {
  const LoadingRows({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: label,
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LinearProgressIndicator(),
        for (var i = 0; i < 3; i++) ...[
          const SizedBox(height: Space.xl),
          for (final fraction in [.55, .9, .7])
            FractionallySizedBox(
              widthFactor: fraction,
              child: Container(
                height: Space.lg,
                color: Brand.rule,
                margin: const EdgeInsets.only(bottom: Space.sm),
              ),
            ),
        ],
      ],
    ),
  );
}
