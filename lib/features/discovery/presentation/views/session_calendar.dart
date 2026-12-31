import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
import '../../../../core/widgets/motion.dart';

Future<DateTime?> showSessionCalendar(
  BuildContext context, {
  required DateTime first,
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
    isScrollControlled: true,
    showDragHandle: false,
    constraints: const BoxConstraints(maxWidth: Space.column),
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 380),
            reverseDuration: Duration(milliseconds: 240),
          ),
    builder: (_) => _Calendar(first: first, last: last, initial: initial),
  );
}

class _Calendar extends StatefulWidget {
  const _Calendar({
    required this.first,
    required this.last,
    required this.initial,
  });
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
    return ((first.weekday % 7 + days) / 7).ceil();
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
            Padding(
              padding: const EdgeInsets.only(left: Space.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text('Choose a date', style: type.titleLarge),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close calendar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: Space.sm),
              child: Text('India time · At least 24 hours ahead'),
            ),
            const SizedBox(height: Space.md),
            const Divider(),
            const SizedBox(height: Space.xs),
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
            ExcludeSemantics(
              child: Row(
                children: [
                  for (final day in const ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                    Expanded(
                      child: Center(child: Text(day, style: type.bodyMedium)),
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
            const SizedBox(height: Space.md),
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
    final count = DateUtils.getDaysInMonth(month.year, month.month);
    final offset = month.weekday % 7;
    return GridView.builder(
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: count + offset,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisExtent: height,
      ),
      itemBuilder: (context, cell) {
        if (cell < offset) return const SizedBox.shrink();
        final day = DateTime(month.year, month.month, cell - offset + 1);
        final enabled =
            !day.isBefore(widget.first) && !day.isAfter(widget.last);
        final active = DateUtils.isSameDay(day, _selected);
        void select() {
          if (active) return;
          HapticFeedback.selectionClick();
          setState(() => _selected = day);
        }

        return Semantics(
          label: DateFormat('EEEE, d MMMM y', 'en_US').format(day),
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
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(Space.xs),
                    child: AnimatedScale(
                      scale: active ? 1 : 0,
                      curve: active ? Curves.easeOutBack : Curves.easeInCubic,
                      duration: motion(
                        context,
                        const Duration(milliseconds: 260),
                      ),
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          color: Brand.teal,
                          shape: BoxShape.circle,
                        ),
                      ),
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
                            ? Colors.white
                            : enabled
                            ? Brand.ink
                            : Brand.rule,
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
