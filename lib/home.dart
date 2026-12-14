part of 'main.dart';

const _homeMuted = Color(0xff5e5850);
const _warmTile = Color(0xffeae2d0);
const _coolTile = Color(0xffe3e8ee);
const _progressTrack = Color(0xffece5d6);

class _Home extends ConsumerWidget {
  const _Home({required this.change});
  final void Function(int, {bool books}) change;

  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t;
    final rows = ref.watch(entries).value ?? const <Json>[];
    final visits = byKind(rows, 'visit');
    final reads = byKind(rows, 'read');
    final first = visits.firstOrNull;
    final next = visits.where((v) => v['book'] != first?['book']).firstOrNull;
    final completed = reads
        .where((r) => r['book'] == (first?['book'] ?? 'Genesis'))
        .length;
    final total = first?['total'] as int? ?? 50;
    final progress = _readingFraction(completed, total);
    void resume(Json? position) =>
        openText(c, position?['ref'] as String? ?? 'Genesis 1');

    return ListView(
      padding: const EdgeInsets.fromLTRB(17, 22, 17, 12),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _greeting(c),
                style: TextStyle(
                  fontSize: 14,
                  color: tone(c, _homeMuted),
                  height: 1.4,
                ),
              ),
            ),
            const AppearanceButton(),
          ],
        ),
        Text(
          t.library,
          style: serif.copyWith(
            fontSize: 34,
            height: 1.18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 22),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: _HomeSurface(
                color: ivory,
                outline: true,
                height: 50,
                onTap: () => change(2),
                child: Row(
                  spacing: 10,
                  children: [
                    const _HomeIcon(
                      _HomeMark.search,
                      color: _homeMuted,
                      size: 20,
                    ),
                    Expanded(
                      child: Text(
                        t.librarySearch,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          color: tone(c, _homeMuted),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _HomeSurface(
              color: navy,
              height: 50,
              horizontal: 12,
              onTap: () => jump(c),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Icon(Icons.arrow_forward, color: Colors.white, size: 17),
                  Text(
                    t.jumpShort,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _HomeSurface(
          color: _warmTile,
          height: 44,
          onTap: () => change(2, books: true),
          child: Row(
            spacing: 10,
            children: [
              const _HomeIcon(_HomeMark.books, color: amber, size: 20),
              Expanded(
                child: Text(
                  t.findBook,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(Icons.navigate_next, color: tone(c, _homeMuted), size: 19),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _HomeHeading(t.resume, link: t.allProgress, onTap: () => change(4)),
        const SizedBox(height: 9),
        _HomeSurface(
          color: ivory,
          outline: true,
          radius: 16,
          horizontal: 16,
          vertical: 16,
          onTap: () => resume(first),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          first == null
                              ? (he(c) ? 'בראשית א׳' : 'Genesis 1')
                              : recordTitle(c, first),
                          style: serif.copyWith(
                            fontSize: 24,
                            height: 1.22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          first == null
                              ? t.firstStudy
                              : t.resumeAt(
                                  segment: number(
                                    c,
                                    (first['index'] as int) + 1,
                                  ),
                                  date: dateLabel(c, first),
                                ),
                          style: TextStyle(
                            fontSize: 13,
                            color: tone(c, _homeMuted),
                          ),
                        ),
                      ],
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: actionColor(c),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Text(
                        first == null ? t.genesis : t.continueReading,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.3,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              _HomeProgress(progress),
              Text(
                total > 0
                    ? t.chaptersCompleted(
                        done: '$completed',
                        total: '$total',
                        percent: '${(progress * 100).round()}%',
                      )
                    : '$completed ${t.chapters}',
                style: TextStyle(fontSize: 12, color: tone(c, _homeMuted)),
              ),
            ],
          ),
        ),
        if (next != null) ...[
          const SizedBox(height: 10),
          _HomeSurface(
            color: ivory,
            outline: true,
            radius: 16,
            height: 49,
            horizontal: 16,
            onTap: () => resume(next),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    recordTitle(c, next),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: serif.copyWith(fontSize: 18),
                  ),
                ),
                Builder(
                  builder: (_) {
                    final fraction = _readingFraction(
                      reads.where((r) => r['book'] == next['book']).length,
                      next['total'] as int? ?? 0,
                    );
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 10,
                      children: [
                        SizedBox(width: 72, child: _HomeProgress(fraction)),
                        SizedBox(
                          width: 30,
                          child: Text(
                            '${(fraction * 100).round()}%',
                            style: TextStyle(
                              fontSize: 12,
                              color: tone(c, _homeMuted),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 22),
        _HomeHeading(t.daily),
        const SizedBox(height: 10),
        asyncBody(
          ref.watch(calendar),
          (items) => IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                for (final item in items)
                  Expanded(child: _DailyTile(item: item)),
              ],
            ),
          ),
          () => ref.invalidate(calendar),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _StudyShortcut(
                title: t.tracker.inline,
                icon: Icons.notes,
                open: () => push(c, const _InlineStudy('Genesis 1')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StudyShortcut(
                title: t.tracker.weekShort,
                icon: Icons.auto_stories_outlined,
                open: () => push(c, const _WeeklyStudy()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _HomeHeading(t.discover, link: t.allTopics, onTap: () => change(1)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, topic) in featuredTopics.indexed)
              _HomeSurface(
                color: i == 0 ? navy : ivory,
                outline: i != 0,
                radius: 22,
                height: 38,
                horizontal: 16,
                onTap: () => push(c, _Topic(slug: topic.$1)),
                child: Text(
                  he(c) ? topic.$2 : topic.$3,
                  style: TextStyle(
                    fontSize: 14,
                    color: i == 0 ? Colors.white : tone(c, ink),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

double _readingFraction(int completed, int total) =>
    total <= 0 ? 0 : (completed / total).clamp(0, 1);

class _HomeProgress extends StatelessWidget {
  const _HomeProgress(this.fraction);
  final double fraction;

  @override
  Widget build(BuildContext context) => LinearProgressIndicator(
    value: fraction,
    minHeight: 6,
    borderRadius: BorderRadius.circular(3),
    trackGap: 0,
    stopIndicatorColor: Colors.transparent,
    color: tone(context, navy),
    backgroundColor: tone(context, _progressTrack),
  );
}

class _HomeHeading extends StatelessWidget {
  const _HomeHeading(this.title, {this.link, this.onTap});
  final String title;
  final String? link;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Flexible(
        child: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      if (link != null)
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              link!,
              style: TextStyle(
                color: tone(context, navy),
                fontSize: 13,
                fontWeight: FontWeight.w500,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
    ],
  );
}

class _DailyTile extends StatelessWidget {
  const _DailyTile({required this.item});
  final Map item;

  @override
  Widget build(BuildContext c) {
    final daf = item['title']['en'] == 'Daf Yomi';
    final subtitle = daf
        ? c.t.babylonianTalmud
        : (he(c) ? item['heRef'] : item['ref']) as String? ?? '';
    final caption = subtitle
        .replaceAll(RegExp(':[^–-]+'), '')
        .replaceAll(RegExp(r'\s*[-–]\s*'), '–');
    return _HomeSurface(
      color: daf ? _coolTile : _warmTile,
      radius: 16,
      height: 102,
      vertical: 13,
      onTap: () => openText(c, calendarReference(item)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Text(
            bilingual(item['title'], he(c)),
            style: TextStyle(fontSize: 12, color: tone(c, _homeMuted)),
          ),
          Text(
            daf ? c.t.todayDaf : bilingual(item['displayValue'], he(c)),
            style: serif.copyWith(
              fontSize: 22,
              height: 1.18,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle.isNotEmpty)
            Text(
              caption,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: tone(c, daf ? navy : amber),
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
    );
  }
}

class _HomeSurface extends StatelessWidget {
  const _HomeSurface({
    required this.color,
    required this.onTap,
    required this.child,
    this.outline = false,
    this.height = 0,
    this.radius = 14,
    this.horizontal = 14,
    this.vertical = 0,
  });
  final Color color;
  final bool outline;
  final VoidCallback onTap;
  final Widget child;
  final double height, radius, horizontal, vertical;

  @override
  Widget build(BuildContext context) => Material(
    color: color == navy ? actionColor(context) : tone(context, color),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: outline ? BorderSide(color: tone(context, line)) : BorderSide.none,
    ),
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontal,
              vertical: vertical,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: 1,
              heightFactor: 1,
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

enum _HomeMark { library, topics, search, saved, progress, books }

class _HomeIcon extends StatelessWidget {
  const _HomeIcon(this.mark, {required this.color, required this.size});
  final _HomeMark mark;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _HomeIconPainter(mark, tone(context, color)),
  );
}

class _HomeIconPainter extends CustomPainter {
  const _HomeIconPainter(this.mark, this.color);
  final _HomeMark mark;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void segment(double x1, double y1, double x2, double y2) =>
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), stroke);
    switch (mark) {
      case _HomeMark.library:
        canvas.drawPath(
          Path()
            ..moveTo(4, 19)
            ..lineTo(4, 5)
            ..quadraticBezierTo(4, 2, 7, 2)
            ..lineTo(20, 2)
            ..lineTo(20, 18)
            ..lineTo(7, 18)
            ..quadraticBezierTo(4, 18, 4, 20)
            ..quadraticBezierTo(4, 22, 7, 22)
            ..lineTo(20, 22),
          stroke,
        );
      case _HomeMark.topics:
        segment(4, 9, 20, 9);
        segment(4, 15, 20, 15);
        segment(10, 4, 8, 20);
        segment(16, 4, 14, 20);
      case _HomeMark.search:
        canvas.drawCircle(const Offset(10.5, 10.5), 6.5, stroke);
        segment(15.3, 15.3, 20, 20);
      case _HomeMark.saved:
        canvas.drawPath(
          Path()
            ..moveTo(6, 3)
            ..lineTo(18, 3)
            ..lineTo(18, 21)
            ..lineTo(12, 17)
            ..lineTo(6, 21)
            ..close(),
          stroke,
        );
      case _HomeMark.progress:
        segment(5, 20, 5, 11);
        segment(12, 20, 12, 4);
        segment(19, 20, 19, 14);
      case _HomeMark.books:
        canvas.drawRect(const Rect.fromLTRB(3, 4, 7, 20), stroke);
        canvas.drawRect(const Rect.fromLTRB(10, 4, 14, 20), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(17, 5)
            ..lineTo(20.5, 4)
            ..lineTo(23, 19)
            ..lineTo(19.5, 20)
            ..close(),
          stroke,
        );
    }
  }

  @override
  bool shouldRepaint(_HomeIconPainter oldDelegate) =>
      oldDelegate.mark != mark || oldDelegate.color != color;
}
