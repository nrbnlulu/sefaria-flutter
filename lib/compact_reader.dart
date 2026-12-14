part of 'main.dart';

enum _CompanionHeight {
  peek,
  half,
  full;

  _CompanionHeight get next => switch (this) {
    peek => half,
    half => full,
    full => peek,
  };

  double extent(double height) => switch (this) {
    peek => math.min(70, height * .35),
    half => height * .46,
    full => height * .76,
  };

  String label(Translations t) => switch (this) {
    peek => t.companionPeek,
    half => t.companionHalf,
    full => t.companionFull,
  };
}

class _CompactReaderBar extends StatelessWidget {
  const _CompactReaderBar({
    super.key,
    required this.title,
    required this.read,
    required this.total,
    required this.coverage,
    required this.tracking,
    required this.jump,
    required this.actions,
    required this.menu,
    required this.motion,
    required this.reduced,
  });

  final String title;
  final int read, total;
  final double coverage;
  final bool tracking, reduced;
  final VoidCallback jump;
  final List<Widget> actions;
  final List<PopupMenuEntry<VoidCallback>> menu;
  final Animation<double>? motion;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        height: 46,
        child: Row(
          children: [
            if (Navigator.canPop(context)) const BackButton(),
            Expanded(
              child: InkWell(
                onTap: jump,
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: serif.copyWith(fontSize: 19),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$read/$total · ${(coverage * 100).round()}%',
                      textDirection: TextDirection.ltr,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Icon(Icons.expand_more, size: 15),
                  ],
                ),
              ),
            ),
            ...actions,
            PopupMenuButton<VoidCallback>(
              key: const ValueKey('compact-reader-menu'),
              tooltip: context.t.readerMenu,
              onSelected: (action) => action(),
              itemBuilder: (_) => menu,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 200, maxWidth: 320),
              icon: Badge(
                isLabelVisible: tracking,
                backgroundColor: _readingGold(context),
                child: const Icon(Icons.more_horiz, size: 22),
              ),
            ),
          ],
        ),
      ),
      _ReadingProgressBar(
        coverage: coverage,
        label: context.t.passagesRead(read: read, total: total),
        motion: motion,
        reduced: reduced,
        compact: true,
      ),
    ],
  );
}

class _CompanionHandle extends StatelessWidget {
  const _CompanionHandle({required this.height, required this.cycle});
  final _CompanionHeight height;
  final VoidCallback cycle;

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: 'companion-handle',
    button: true,
    label: context.t.resizeCompanion,
    value: height.label(context.t),
    child: InkWell(
      key: const ValueKey('companion-handle'),
      onTap: cycle,
      child: SizedBox(
        height: 24,
        child: Center(
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.onSurface
                  .withValues(alpha: .28),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CompactCompanionTabs extends StatelessWidget {
  const _CompactCompanionTabs({
    required this.names,
    required this.counts,
    required this.selected,
    required this.select,
    required this.close,
  });
  final List<String> names;
  final List<int?> counts;
  final int selected;
  final ValueChanged<int> select;
  final VoidCallback close;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (index, name) in names.indexed)
        Expanded(
          child: Semantics(
            identifier: 'companion-tab-$index',
            selected: selected == index,
            button: true,
            child: InkWell(
              onTap: () => select(index),
              child: Container(
                height: 36,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selected == index
                          ? tone(context, navy)
                          : tone(context, line),
                      width: selected == index ? 2 : 1,
                    ),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text.rich(
                    TextSpan(
                      text: name,
                      children: [
                        if (counts[index] case final count?)
                          TextSpan(
                            text: ' $count',
                            style: const TextStyle(fontWeight: FontWeight.w400),
                          ),
                      ],
                    ),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      IconButton(
        key: const ValueKey('companion-collapse'),
        tooltip: context.t.companionPeek,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        onPressed: close,
        icon: const Icon(Icons.close, size: 17),
      ),
    ],
  );
}

class _CompactTextGlint extends StatelessWidget {
  const _CompactTextGlint({
    required this.motion,
    required this.gold,
    required this.child,
  });
  final _SourceReadingMotion motion;
  final Color gold;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: motion.clock,
    child: child,
    builder: (_, child) {
      final phase = _phase(motion.age, 0, 900);
      final alpha = math.sin(phase * math.pi);
      final direction = Directionality.of(context);
      return ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) {
          final start =
              (direction == TextDirection.rtl ? 1 - phase : phase) *
              bounds.width;
          return LinearGradient(
            colors: [
              gold.withValues(alpha: alpha * .38),
              gold.withValues(alpha: alpha),
              gold.withValues(alpha: alpha * .38),
            ],
          ).createShader(Rect.fromLTWH(start - 44, 0, 88, bounds.height));
        },
        child: child,
      );
    },
  );
}

class _CompactVerseMarker extends StatelessWidget {
  const _CompactVerseMarker({
    required this.index,
    required this.count,
    required this.current,
    required this.skimmed,
    required this.toggle,
    required this.motion,
  });

  final int index, count;
  final bool current, skimmed;
  final VoidCallback? toggle;
  final _SourceReadingMotion? motion;

  @override
  Widget build(BuildContext context) {
    final gold = _readingGold(context);
    final tint = _readingTint(count);
    final label = context.t.togglePassageRead(
      verse: number(context, index + 1),
      state: count > 0
          ? context.t.readTimes(count: count)
          : skimmed
          ? context.t.skimmed
          : context.t.passageUnread,
    );
    return Semantics(
      identifier: 'passage-margin-$index',
      button: true,
      toggled: count > 0,
      label: label,
      value: current ? context.t.readingLine : null,
      child: GestureDetector(
        key: ValueKey('passage-margin-$index'),
        behavior: HitTestBehavior.opaque,
        onTap: toggle,
        child: SizedBox(
          width: 36,
          child: Stack(
            alignment: Alignment.topCenter,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _CompactVerseRail(
                    color: count > 0
                        ? tint
                        : Theme.of(context).colorScheme.onSurface
                              .withValues(alpha: .19),
                    count: count,
                    skimmed: skimmed,
                    gold: gold,
                  ),
                ),
              ),
              if (current)
                Positioned(
                  top: 10,
                  child: Container(
                    key: const ValueKey('focused-verse-ring'),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: gold, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: gold.withValues(alpha: .5),
                          blurRadius: 9,
                        ),
                      ],
                    ),
                  ),
                ),
              if (count > 0 || motion != null)
                Positioned(
                  top: 12,
                  child: _ReadingDot(
                    key: ValueKey('passage-read-badge-$index'),
                    gold: current ? gold : tint,
                    count: count,
                    motion: motion,
                    compact: true,
                  ),
                ),
              if (motion case final event?) ...[
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      key: ValueKey('reading-glint-$index'),
                      painter: _ReadingFlare(event, gold, margin: true),
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: 10,
                  start: 28,
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: event.clock,
                      builder: (_, child) {
                        final progress = _phase(event.age, 90, 960);
                        return Opacity(
                          opacity: _phase(event.age, 90, 230) * (1 - progress),
                          child: Transform.translate(
                            offset: Offset(0, -20 * progress),
                            child: child,
                          ),
                        );
                      },
                      child: Text(
                        event.count > 1 ? '×${event.count}' : '+1',
                        style: TextStyle(
                          color: gold,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactVerseRail extends CustomPainter {
  const _CompactVerseRail({
    required this.color,
    required this.count,
    required this.skimmed,
    required this.gold,
  });

  final Color color, gold;
  final int count;
  final bool skimmed;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final paint = Paint()..strokeCap = StrokeCap.round;
    paint
      ..color = color
      ..strokeWidth = count >= 3
          ? 5
          : count == 2
          ? 3.5
          : 2;
    if (count > 0) {
      canvas.drawLine(Offset(x, 2), Offset(x, size.height - 2), paint);
      return;
    }
    for (var y = 2.0; y < size.height; y += 9) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, math.min(y + 4, size.height)),
        paint,
      );
    }
    if (!skimmed) return;
    paint
      ..color = gold
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final ring = Rect.fromCircle(center: Offset(x, 22), radius: 9);
    for (var i = 0; i < 8; i++) {
      canvas.drawArc(ring, i * math.pi / 4, math.pi / 7, false, paint);
    }
  }

  @override
  bool shouldRepaint(_CompactVerseRail old) =>
      count != old.count ||
      color != old.color ||
      skimmed != old.skimmed ||
      gold != old.gold;
}
