import 'package:material_ui/material_ui.dart';

import '../theme/brand.dart';
import 'motion.dart';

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
    child: Pulse(
      child: Column(
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.xxl),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Bone(width: 48, height: 48, radius: 24),
                  const SizedBox(width: Space.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final fraction in [.5, .9, .7])
                          FractionallySizedBox(
                            widthFactor: fraction,
                            child: const _Bone(height: Space.lg),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class _Bone extends StatelessWidget {
  const _Bone({this.width, required this.height, this.radius = Space.xs});
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    margin: const EdgeInsets.only(bottom: Space.sm),
    decoration: BoxDecoration(
      color: Brand.rule,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}
