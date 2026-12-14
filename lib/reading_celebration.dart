part of 'main.dart';

class _ReadingCelebration {
  _ReadingCelebration(this.counts) : sources = counts.keys.toList()..sort();

  /// Zero means a manual completion: show the saved badge without rolling it.
  final Map<int, int> counts;
  final List<int> sources;

  static const duration = 2200;
  int delay(int index) {
    final position = sources.indexOf(index);
    if (position < 0) return 0;
    return position * math.min(90, 720 ~/ math.max(1, sources.length - 1));
  }

  String label(BuildContext context) {
    final t = context.t;
    if (sources.length > 1) {
      return t.readingBatchCompleted(count: sources.length);
    }
    final source = number(context, sources.single + 1);
    final count = counts[sources.single]!;
    if (count < 2) return t.readingCompleted(source: source);
    final time = switch (count) {
      2 => t.readingSecondTime,
      3 => t.readingThirdTime,
      _ => t.readingNthTime(count: count),
    };
    return t.rereadCompleted(source: source, time: time);
  }
}

class _SourceReadingMotion {
  const _SourceReadingMotion(this.clock, this.celebration, this.index);
  final Animation<double> clock;
  final _ReadingCelebration celebration;
  final int index;

  double get age =>
      clock.value * _ReadingCelebration.duration - celebration.delay(index);
  int get count => celebration.counts[index]!;
}

double _phase(double age, int start, int end) =>
    ((age - start) / (end - start)).clamp(0, 1);

class _ReadingToast extends StatelessWidget {
  const _ReadingToast(this.celebration, this.clock);
  final _ReadingCelebration celebration;
  final Animation<double>? clock;

  @override
  Widget build(BuildContext context) {
    final gold = _readingGold(context);
    final message = Semantics(
      liveRegion: true,
      child: Material(
        key: const ValueKey('reading-celebration-message'),
        color: tone(context, ivory),
        elevation: 5,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: gold.withValues(alpha: .55)),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle, color: gold, size: 20),
              const SizedBox(width: 8),
              Flexible(child: Text(celebration.label(context))),
            ],
          ),
        ),
      ),
    );
    final animation = clock;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: animation == null
          ? message
          : AnimatedBuilder(
              animation: animation,
              child: message,
              builder: (_, child) {
                final age = animation.value * _ReadingCelebration.duration;
                final pop = Curves.easeOutBack.transform(_phase(age, 0, 360));
                final float = Curves.easeOut.transform(_phase(age, 120, 860));
                return Stack(
                  clipBehavior: Clip.none,
                  alignment: AlignmentDirectional.centerEnd,
                  children: [
                    Opacity(
                      opacity:
                          _phase(age, 0, 100) *
                          (1 - _phase(age, 1840, _ReadingCelebration.duration)),
                      child: Transform.translate(
                        offset: Offset(0, 12 * (1 - pop)),
                        child: Transform.scale(
                          scale: .92 + .08 * pop,
                          child: child,
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      end: 14,
                      top: -8 - 30 * float,
                      child: ExcludeSemantics(
                        child: Opacity(
                          opacity: _phase(age, 120, 220) * (1 - float),
                          child: Text(
                            '+${celebration.sources.length}',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: gold,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _ReadingFlare extends CustomPainter {
  _ReadingFlare(
    this.motion,
    this.gold, {
    required this.margin,
    this.compact = false,
  }) : super(repaint: motion.clock);
  final _SourceReadingMotion motion;
  final Color gold;
  final bool margin;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final age = motion.age;
    if (age < 0 || age >= 1000) return;
    final paint = Paint();
    if (!margin) {
      final alpha = .6 * (1 - Curves.easeOut.transform(_phase(age, 0, 1000)));
      final shape = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          1,
          1,
          size.width - 2,
          math.max(0, size.height - (compact ? 2 : 18)),
        ),
        Radius.circular(compact ? 7 : 12),
      );
      paint
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..color = gold.withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawRRect(shape, paint);
      paint
        ..strokeWidth = 1
        ..maskFilter = null;
      canvas.drawRRect(shape, paint);
      return;
    }

    final x = size.width / 2;
    final center = Offset(x, 22);
    final sweep = _phase(age, 0, 720);
    final y = sweep * size.height;
    final bright = gold.withValues(alpha: math.sin(math.pi * sweep));
    paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [gold.withValues(alpha: 0), bright, gold.withValues(alpha: 0)],
    ).createShader(Rect.fromLTWH(x - 2, y - 28, 4, 56));
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Rect.fromLTWH(x - 2, y - 28, 4, 56), paint);
    canvas.restore();
    paint.shader = null;

    final ring = Curves.easeOut.transform(_phase(age, 20, 650));
    paint
      ..color = gold.withValues(alpha: .9 * (1 - ring))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, 7 + 24 * ring, paint);

    final spark = Curves.easeOut.transform(_phase(age, 120, 770));
    paint.style = PaintingStyle.fill;
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4 - .2;
      final distance = 6 + (i.isEven ? 29 : 22) * spark;
      paint.color = (i.isEven ? gold : _readingTint(3)).withValues(
        alpha: _phase(age, 120, 165) * (1 - spark),
      );
      canvas.drawCircle(
        center + Offset(math.cos(angle) * distance, math.sin(angle) * distance),
        2.5 * (1 - .75 * spark),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ReadingFlare oldDelegate) =>
      oldDelegate.motion != motion ||
      oldDelegate.gold != gold ||
      oldDelegate.margin != margin ||
      oldDelegate.compact != compact;
}

class _ReadingDot extends StatelessWidget {
  const _ReadingDot({
    super.key,
    required this.gold,
    required this.count,
    required this.motion,
    this.compact = false,
  });
  final Color gold;
  final int count;
  final _SourceReadingMotion? motion;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    Widget digit(int value) => value == 0 || (compact && value == 1)
        ? const Icon(Icons.check, size: 13, color: ink)
        : Padding(
            padding: const EdgeInsets.all(2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$value',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: ink,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          );
    Widget dot(Widget child) => Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: gold,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).scaffoldBackgroundColor,
            spreadRadius: 3,
          ),
        ],
      ),
      child: child,
    );
    final animation = motion;
    if (animation == null) return dot(digit(count));
    return AnimatedBuilder(
      animation: animation.clock,
      builder: (_, _) {
        final age = animation.age;
        if (age < 0) {
          return animation.count > 1
              ? dot(digit(animation.count - 1))
              : const SizedBox.shrink();
        }
        final rise = _phase(age, 0, 530);
        final scale = .42 + .58 * Curves.easeOutBack.transform(rise);
        if (animation.count == 0) {
          return Transform.scale(scale: scale, child: dot(digit(count)));
        }
        final roll = Curves.easeOut.transform(_phase(age, 80, 440));
        return Transform.scale(
          scale: scale,
          child: dot(
            ClipRect(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (animation.count > 1 && roll < 1)
                    FractionalTranslation(
                      translation: Offset(0, -roll),
                      child: digit(animation.count - 1),
                    ),
                  FractionalTranslation(
                    translation: Offset(0, 1 - roll),
                    child: digit(animation.count),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ReadingProgressBar extends StatelessWidget {
  const _ReadingProgressBar({
    required this.coverage,
    required this.label,
    required this.motion,
    required this.reduced,
    this.compact = false,
  });
  final double coverage;
  final String label;
  final Animation<double>? motion;
  final bool reduced;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    Widget bar(double value, Color color, double height) =>
        LinearProgressIndicator(
          key: const ValueKey('chapter-coverage'),
          value: value.clamp(0, 1),
          minHeight: height,
          borderRadius: BorderRadius.circular(4),
          backgroundColor: Theme.of(context).colorScheme.onSurface
              .withValues(alpha: .1),
          color: color,
          semanticsLabel: label,
        );
    final base = compact ? _readingGold(context) : _readingBlue;
    final height = compact ? 2.0 : 2.5;
    if (reduced) return bar(coverage, base, height);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: coverage, end: coverage),
      duration: const Duration(milliseconds: 540),
      curve: Curves.easeOutBack,
      builder: (_, value, _) {
        final animation = motion;
        if (animation == null) return bar(value, base, height);
        return AnimatedBuilder(
          animation: animation,
          builder: (_, _) {
            final age = animation.value * _ReadingCelebration.duration;
            final flash = _phase(age, 0, 160) * (1 - _phase(age, 160, 880));
            final color = Color.lerp(
              base,
              compact ? const Color(0xffffdf93) : _readingGold(context),
              flash,
            )!;
            return DecoratedBox(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: flash * .6),
                    blurRadius: flash * 10,
                  ),
                ],
              ),
              child: bar(value, color, height),
            );
          },
        );
      },
    );
  }
}
