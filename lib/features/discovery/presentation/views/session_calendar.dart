import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/search.dart';

const _yellow = Color(0xfffff3c9);
const _amber = Color(0xff906600);
const _muted = Color(0xff717382);
const _faint = Color(0xffa2a3ad);

enum _Opening {
  couple(Color(0xffda5032), 'Couple portraits'),
  solo(Color(0xff158ce2), 'Solo portraits'),
  both(Color(0xffe9b617), 'Solo and couple portraits');

  const _Opening(this.color, this.label);
  final Color color;
  final String label;
}

Future<DateTime?> showSessionCalendar(
  BuildContext context, {
  required DateTime first,
  required Future<SearchPage> Function() preview,
  required bool local,
  DateTime? selected,
}) {
  final last = DateTime(first.year + 1, first.month, first.day);
  final initial =
      selected == null || selected.isBefore(first) || selected.isAfter(last)
      ? first
      : selected;
  return showModalBottomSheet<DateTime>(
    context: context,
    useSafeArea: true,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    showDragHandle: false,
    constraints: const BoxConstraints(maxWidth: Space.column),
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 380),
            reverseDuration: Duration(milliseconds: 240),
          ),
    builder: (_) => _Calendar(
      first: first,
      last: last,
      initial: initial,
      preview: preview,
      local: local,
    ),
  );
}

class _Calendar extends StatefulWidget {
  const _Calendar({
    required this.first,
    required this.last,
    required this.initial,
    required this.preview,
    required this.local,
  });
  final Future<SearchPage> Function() preview;
  final bool local;
  final DateTime first;
  final DateTime last;
  final DateTime initial;

  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  late DateTime _selected = widget.initial;
  late int _page = DateUtils.monthDelta(widget.first, _selected);
  late final _pages = PageController(initialPage: _page);
  late final _lastPage = DateUtils.monthDelta(widget.first, widget.last);

  final _openings = <DateTime, _Opening>{};
  String? _status = 'Checking upcoming times…';

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  Future<void> _loadPreview() async {
    try {
      final page = await widget.preview();
      if (!mounted) return;
      for (final offer in page.items) {
        final start = indiaTime(offer.nextStart);
        final day = DateTime(start.year, start.month, start.day);
        final style = switch (offer.style) {
          'solo' => _Opening.solo,
          'couple' => _Opening.couple,
          _ => null,
        };
        if (style == null) continue;
        _openings.update(
          day,
          (old) => old == style ? style : _Opening.both,
          ifAbsent: () => style,
        );
      }
      setState(() => _status = null);
    } on SearchIssue {
      if (mounted) setState(() => _status = 'Time preview unavailable');
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  DateTime _month(int page) =>
      DateTime(widget.first.year, widget.first.month + page);
  int _rows(int page) {
    final first = _month(page);
    final days = DateUtils.getDaysInMonth(first.year, first.month);
    return ((first.weekday - 1 + days) / 7).ceil();
  }

  void _move(int delta) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(_page + delta);
    } else {
      _pages.animateToPage(
        _page + delta,
        duration: motion(context, const Duration(milliseconds: 330)),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final month = _month(_page);
    final height = math.max(
      Space.target,
      MediaQuery.textScalerOf(context).scale(32),
    );
    final date = DateFormat('EEE, d MMM y', 'en_US').format(_selected);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Space.md,
          Space.md,
          Space.md,
          Space.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                height: Space.xs,
                width: 36,
                decoration: const ShapeDecoration(
                  shape: StadiumBorder(),
                  color: Brand.rule,
                ),
              ),
            ),
            const SizedBox(height: Space.sm),
            Row(
              children: [
                const SizedBox(width: Space.target),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Choose a date',
                      textAlign: TextAlign.center,
                      style: type.titleLarge,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close calendar',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: _page == 0 ? null : () => _move(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    header: true,
                    child: Smooth(
                      child: Text(
                        DateFormat('MMMM y', 'en_US').format(month),
                        key: ValueKey(month),
                        style: type.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: _page == _lastPage ? null : () => _move(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: Space.md),
            ExcludeSemantics(
              child: Row(
                children: [
                  for (final day in const [
                    'Mon',
                    'Tue',
                    'Wed',
                    'Thu',
                    'Fri',
                    'Sat',
                    'Sun',
                  ])
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            day,
                            style: type.bodyMedium?.copyWith(
                              color: day == 'Sat' || day == 'Sun'
                                  ? _faint
                                  : _muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Space.sm),
            AnimatedContainer(
              duration: motion(context),
              curve: Curves.easeOutCubic,
              height: _rows(_page) * height,
              child: PageView.builder(
                controller: _pages,
                itemCount: _lastPage + 1,
                onPageChanged: (index) => setState(() => _page = index),
                itemBuilder: (context, index) => _grid(_month(index), height),
              ),
            ),
            const SizedBox(height: Space.lg),
            Semantics(
              liveRegion: true,
              child: Smooth(
                child: Text(
                  _status ??
                      (_openings[_selected] == null
                          ? 'No highlighted times'
                          : '${_openings[_selected]!.label} · Next opening'),
                  key: ValueKey((_selected, _status)),
                  textAlign: TextAlign.center,
                  style: type.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: Space.xs),
            Text(
              widget.local
                  ? 'Sample times · India · 24 hours ahead'
                  : 'India time · At least 24 hours ahead',
              style: type.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Space.lg),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.sm),
              child: PrimaryAction(
                'Use $date',
                icon: Icons.check,
                onPressed: () => Navigator.pop(context, _selected),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _grid(DateTime month, double height) {
    final offset = month.weekday - 1;
    return GridView.builder(
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: _rows(DateUtils.monthDelta(widget.first, month)) * 7,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisExtent: height,
      ),
      itemBuilder: (context, cell) {
        final day = DateTime(month.year, month.month, cell - offset + 1);
        if (day.month != month.month) {
          return ExcludeSemantics(
            child: Center(
              child: Text(
                '${day.day}',
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: _faint),
              ),
            ),
          );
        }
        final opening = _openings[day];
        final enabled =
            !day.isBefore(widget.first) && !day.isAfter(widget.last);
        final active = DateUtils.isSameDay(day, _selected);
        void select() {
          if (active) return;
          HapticFeedback.selectionClick();
          setState(() => _selected = day);
        }

        return Semantics(
          label: [
            DateFormat('EEEE, d MMMM y', 'en_US').format(day),
            if (opening != null) opening.label,
          ].join(', '),
          button: true,
          enabled: enabled,
          selected: active,
          onTap: enabled ? select : null,
          excludeSemantics: true,
          child: InkResponse(
            onTap: enabled ? select : null,
            containedInkWell: true,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Center(
                  child: SizedBox.square(
                    dimension: math.min(
                      height - 4,
                      (MediaQuery.sizeOf(context).width - 24) / 7 - 6,
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AnimatedScale(
                          scale: active ? 1 : 0,
                          curve: active
                              ? Curves.easeOutBack
                              : Curves.easeInCubic,
                          duration: motion(
                            context,
                            const Duration(milliseconds: 260),
                          ),
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              color: _yellow,
                              borderRadius: BorderRadius.all(
                                Radius.circular(Space.radius),
                              ),
                            ),
                          ),
                        ),
                        if (opening != null) ...[
                          DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: opening.color,
                                width: 1.4,
                              ),
                              borderRadius: BorderRadius.circular(Space.radius),
                            ),
                          ),
                          Positioned(
                            top: 0,
                            right: 0,
                            child: Container(
                              width: Space.md,
                              height: Space.md,
                              decoration: BoxDecoration(
                                color: opening.color,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  width: 2,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(Space.xs),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AnimatedDefaultTextStyle(
                      duration: motion(
                        context,
                        const Duration(milliseconds: 140),
                      ),
                      style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                        color: active
                            ? _amber
                            : enabled
                            ? Brand.ink
                            : _faint,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      ),
                      child: Text('${day.day}'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
