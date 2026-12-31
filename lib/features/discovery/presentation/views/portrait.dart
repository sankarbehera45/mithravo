import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../domain/search.dart';

/// Only the three fictional emulator listings may use illustrative photography.
String? samplePhoto(Offer offer, bool local) {
  if (!local || !kDebugMode) return null;
  return switch (offer.id) {
    'anu' => 'assets/sample_portraits/solo.jpg',
    'maya' => 'assets/sample_portraits/man.jpg',
    'kiran' => 'assets/sample_portraits/couple.jpg',
    _ => null,
  };
}

class Portrait extends StatelessWidget {
  const Portrait(this.path, {super.key, this.full = false});
  final String path;
  final bool full;

  @override
  Widget build(BuildContext context) {
    final photo = ClipRRect(
      borderRadius: BorderRadius.circular(full ? 0 : Space.radius),
      child: Image.asset(
        path,
        fit: full ? BoxFit.contain : BoxFit.cover,
        alignment: full ? Alignment.center : const Alignment(0, -.48),
        cacheWidth: full
            ? null
            : (MediaQuery.devicePixelRatioOf(context) *
                      MediaQuery.sizeOf(context).width)
                  .round()
                  .clamp(360, 960),
        semanticLabel: 'Illustrative sample photograph',
        errorBuilder: (_, _, _) => const ColoredBox(
          color: Brand.wash,
          child: Center(child: Icon(Icons.image_not_supported_outlined)),
        ),
      ),
    );
    return MediaQuery.disableAnimationsOf(context)
        ? photo
        : Hero(tag: path, child: photo);
  }
}

class SessionCover extends StatelessWidget {
  const SessionCover(this.path, {super.key});
  final String path;

  void _enlarge(BuildContext context) => Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => Scaffold(
        backgroundColor: Brand.ink,
        appBar: AppBar(
          backgroundColor: Brand.ink,
          foregroundColor: Colors.white,
          title: const Text('Sample photograph'),
        ),
        body: SafeArea(
          child: Center(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Portrait(path, full: true),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Enlarge sample photograph',
    excludeSemantics: true,
    onTap: () => _enlarge(context),
    child: GestureDetector(
      onTap: () => _enlarge(context),
      child: AspectRatio(
        aspectRatio: 1.52,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Portrait(path),
            const Positioned(
              right: Space.md,
              bottom: Space.md,
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Brand.paper,
                child: Icon(Icons.open_in_full, color: Brand.ink, size: 18),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class SessionSummary extends StatelessWidget {
  const SessionSummary(this.offer, this.style, {super.key});
  final Offer offer;
  final String style;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: Space.md,
    runSpacing: Space.xs,
    children: [
      _Label(
        offer.style == 'couple' ? Icons.people_outline : Icons.person_outline,
        style,
      ),
      _Label(Icons.schedule, '${offer.durationMinutes} min'),
      _Label(
        Icons.location_on_outlined,
        '${(offer.distanceM / 1000).toStringAsFixed(1)} km',
      ),
    ],
  );
}

class _Label extends StatelessWidget {
  const _Label(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: Brand.muted),
      const SizedBox(width: Space.xs),
      Flexible(child: Text(text)),
    ],
  );
}
