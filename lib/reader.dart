part of 'main.dart';

enum Language { hebrew, both, english }

const _readingBlue = Color(0xff4f6d82);
const _compactReaderWidth = 600.0;
Color _readingGold(BuildContext c) =>
    isDark(c) ? const Color(0xffc8a567) : amber;

Widget _selectionAction(String label, IconData icon, VoidCallback run) =>
    Expanded(
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.all(4),
        ),
        onPressed: run,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20),
            const SizedBox(height: 3),
            Text(label, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );

class ReaderPage extends HookConsumerWidget {
  const ReaderPage({super.key, required this.reference, this.index});
  final String reference;
  final int? index;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final target = useState(reference);
    final display = ref.watch(
      entries.select(
        (s) =>
            s.value?.where((r) => r['id'] == 'preference/display').firstOrNull,
      ),
    );
    final lang = useState(
      Language.values.where((v) => v.name == display?['lang']).firstOrNull ??
          Language.hebrew,
    );
    final font = useState(
      (display?['size'] as num?)?.toDouble().clamp(16, 36).toDouble() ?? 22.0,
    );
    final find = useState(false);
    final horizon = useState(true);
    final t = c.t;
    final provider = passage(target.value);
    final result = ref.watch(provider);
    final study = ref.watch(entries);
    final p = result.value;
    final saved =
        ref.watch(savedRefs).value?.any((r) => r.reference == p?.reference) ??
        false;
    final goToEnd = useRef(false);
    void go(String reference, {bool end = false}) {
      goToEnd.value = end;
      target.value = reference;
      find.value = false;
    }

    final settings = IconButton(
      tooltip: t.settings,
      constraints: const BoxConstraints.tightFor(width: 40, height: 48),
      padding: EdgeInsets.zero,
      iconSize: 20,
      onPressed: () async {
        await showDialog<void>(
          context: c,
          builder: (ctx) => HookBuilder(
            builder: (_) {
              final l = useState(lang.value);
              final size = useState(font.value);
              return AlertDialog(
                title: Text(t.settings),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    choices([t.hebrew, t.both, t.english], l.value.index, (v) {
                      l.value = Language.values[v];
                      lang.value = l.value;
                    }),
                    Text(t.size),
                    Slider(
                      value: size.value,
                      min: 16,
                      max: 36,
                      divisions: 10,
                      onChanged: (v) {
                        size.value = v;
                        font.value = v;
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(t.appearance),
                    const AppearanceSettings(),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(t.close),
                  ),
                ],
              );
            },
          ),
        );
        if (c.mounted) {
          await writeLocal(
            c,
            ref,
            (db) => putEntry(db, 'preference', 'display', {
              'lang': lang.value.name,
              'size': font.value,
            }),
          );
        }
      },
      icon: const Icon(Icons.text_fields),
    );
    final search = IconButton(
      onPressed: () => find.value = !find.value,
      constraints: const BoxConstraints.tightFor(width: 40, height: 48),
      padding: EdgeInsets.zero,
      iconSize: 20,
      tooltip: t.find,
      icon: const Icon(Icons.search),
    );
    return LayoutBuilder(
      builder: (_, bounds) {
        final compact = bounds.maxWidth <= _compactReaderWidth;
        final showCompactHeader = compact && p != null && study.value != null;
        return Scaffold(
          appBar: showCompactHeader
              ? null
              : AppBar(
                  titleTextStyle: TextStyle(
                    fontFamily: 'Heebo',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(c).colorScheme.onSurface,
                  ),
                  bottom: p?.previous == null
                      ? null
                      : PreferredSize(
                          preferredSize: const Size.fromHeight(48),
                          child: shell(
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Semantics(
                                  identifier: 'previous-section-top',
                                  child: TextButton.icon(
                                    key: const ValueKey('previous-section-top'),
                                    onPressed: () => go(p!.previous!),
                                    icon: const Icon(Icons.arrow_back),
                                    label: Text(t.previous),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                  title: InkWell(
                    onTap: () => jump(c, book: p?.bookKey ?? 'Genesis'),
                    child: Text(
                      p == null
                          ? t.reading
                          : he(c)
                          ? p.heReference
                          : p.reference,
                    ),
                  ),
                  actions: [
                    if (p != null && _torahBooks.contains(p.bookKey))
                      IconButton(
                        tooltip: t.tracker.inline,
                        constraints: const BoxConstraints.tightFor(
                          width: 36,
                          height: 40,
                        ),
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.notes),
                        onPressed: () => push(c, _InlineStudy(p.reference)),
                      ),
                    IconButton(
                      tooltip: horizon.value
                          ? t.hideReadingHorizon
                          : t.showReadingHorizon,
                      iconSize: 20,
                      constraints: const BoxConstraints.tightFor(
                        width: 36,
                        height: 40,
                      ),
                      padding: EdgeInsets.zero,
                      color: horizon.value ? _readingGold(c) : null,
                      onPressed: () => horizon.value = !horizon.value,
                      icon: Icon(
                        horizon.value
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                    IconButton(
                      tooltip: t.myNotes,
                      constraints: const BoxConstraints.tightFor(
                        width: 36,
                        height: 40,
                      ),
                      padding: EdgeInsets.zero,
                      iconSize: 20,
                      onPressed: p == null
                          ? null
                          : () => push(c, NotesPage(book: p.bookKey)),
                      icon: Badge(
                        isLabelVisible: _annotations(
                          ref.watch(entries).value ?? [],
                        ).any((r) => r['book'] == p?.bookKey),
                        child: const Icon(Icons.edit_note),
                      ),
                    ),
                    search,
                    settings,
                    IconButton(
                      tooltip: saved ? t.isSaved : t.save,
                      constraints: const BoxConstraints.tightFor(
                        width: 36,
                        height: 40,
                      ),
                      padding: EdgeInsets.zero,
                      iconSize: 20,
                      onPressed: p == null
                          ? null
                          : () => writeLocal(
                              c,
                              ref,
                              (db) => setSaved(db, p, !saved),
                            ),
                      icon: Icon(
                        saved ? Icons.bookmark : Icons.bookmark_border,
                      ),
                    ),
                  ],
                ),
          body: SafeArea(
            top: showCompactHeader,
            bottom: showCompactHeader,
            child: shell(
              asyncBody(
                result,
                (data) => asyncBody(
                  study,
                  (rows) => _Reading(
                    key: ValueKey(target.value),
                    compact: compact,
                    p: data,
                    initial: goToEnd.value
                        ? math.max(data.hebrew.length, data.english.length) - 1
                        : (target.value == reference ? index : null) ??
                              (data.focus == 0
                                  ? (rows
                                            .where(
                                              (r) =>
                                                  r['kind'] == 'visit' &&
                                                  r['ref'] == data.reference,
                                            )
                                            .firstOrNull?['index']
                                        as int?)
                                  : null),
                    resume:
                        !goToEnd.value &&
                            (target.value != reference || index == null) &&
                            data.focus == 0
                        ? rows
                              .where(
                                (r) =>
                                    r['kind'] == 'visit' &&
                                    r['ref'] == data.reference,
                              )
                              .firstOrNull
                        : null,
                    horizon: horizon.value,
                    lang: lang.value,
                    font: font.value,
                    find: find.value,
                    close: () => find.value = false,
                    go: go,
                    previous: data.previous == null
                        ? null
                        : () => go(data.previous!, end: true),
                    compactActions: [search, settings],
                    toggleHorizon: () => horizon.value = !horizon.value,
                    savedOffline: saved,
                    toggleOffline: () =>
                        writeLocal(c, ref, (db) => setSaved(db, data, !saved)),
                  ),
                  () => ref.invalidate(entries),
                ),
                () => ref.invalidate(provider),
              ),
            ),
          ),
        );
      },
    );
  }
}

typedef _MarginText = ({RenderEditable editable, List<WordRange> ranges});
typedef _MarginFocus = ({RenderEditable editable, int offset});

class _PassageMargin extends StatelessWidget {
  const _PassageMargin({
    required this.index,
    required this.read,
    required this.skipped,
    required this.skimmed,
    required this.count,
    required this.current,
    required this.toggle,
    required this.texts,
    required this.focus,
    required this.motion,
  });
  final int index;
  final bool read, skipped, current;
  final bool skimmed;
  final int count;
  final ValueChanged<Offset>? toggle;
  final List<_MarginText> Function() texts;
  final _MarginFocus? Function() focus;
  final _SourceReadingMotion? motion;

  @override
  Widget build(BuildContext c) {
    final label = c.t.togglePassageRead(
      verse: number(c, index + 1),
      state: read ? c.t.passageRead : c.t.passageUnread,
    );
    return Semantics(
      identifier: 'passage-margin-$index',
      button: true,
      toggled: read,
      label: label,
      value: current ? c.t.readingLine : null,
      onTap: toggle == null
          ? null
          : () => toggle!(
              (c.findRenderObject() as RenderBox).localToGlobal(
                const Offset(20, 0),
              ),
            ),
      child: Tooltip(
        message: label,
        child: GestureDetector(
          key: ValueKey('passage-margin-$index'),
          behavior: HitTestBehavior.opaque,
          onTapUp: toggle == null ? null : (d) => toggle!(d.globalPosition),
          child: SizedBox(
            width: 40,
            child: Stack(
              alignment: Alignment.topCenter,
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MarginPainter(
                      color: _readingTint(count),
                      unreadColor: Theme.of(c).colorScheme.onSurface
                          .withValues(alpha: .16),
                      read: read,
                      skipped: skipped,
                      skimmed: skimmed,
                      count: count,
                      texts: texts,
                      focus: focus,
                      origin: () => (c.findRenderObject() as RenderBox)
                          .localToGlobal(Offset.zero)
                          .dy,
                    ),
                  ),
                ),
                if (motion != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        key: ValueKey('reading-glint-$index'),
                        painter: _ReadingFlare(
                          motion!,
                          _readingGold(c),
                          margin: true,
                        ),
                      ),
                    ),
                  ),
                if (read || count > 0 || motion != null)
                  Positioned(
                    top: 12,
                    child: _ReadingDot(
                      key: ValueKey('passage-read-badge-$index'),
                      gold: isDark(c)
                          ? _readingGold(c)
                          : const Color(0xffc8a567),
                      count: count,
                      motion: motion,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MarginPainter extends CustomPainter {
  const _MarginPainter({
    required this.color,
    required this.read,
    required this.skipped,
    required this.skimmed,
    required this.count,
    required this.unreadColor,
    required this.texts,
    required this.origin,
    required this.focus,
  });
  final Color color, unreadColor;
  final bool read, skipped;
  final bool skimmed;
  final int count;
  final List<_MarginText> Function() texts;
  final double Function() origin;
  final _MarginFocus? Function() focus;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = read && count >= 2 ? (count >= 3 ? 4 : 3) : 2
      ..strokeCap = StrokeCap.round;
    final x = size.width / 2;
    if (read) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    } else if (skimmed) {
      paint.color = unreadColor;
      final outline = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 3, 1, 6, math.max(0, size.height - 2)),
        const Radius.circular(3),
      );
      final path = Path()..addRRect(outline);
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      for (final edge in path.computeMetrics()) {
        for (var start = 0.0; start < edge.length; start += 8) {
          canvas.drawPath(
            edge.extractPath(start, math.min(start + 4, edge.length)),
            paint,
          );
        }
      }
    } else {
      final bands = <({double top, double bottom})>[];
      final top = origin();
      for (final text in texts()) {
        if (!text.editable.hasSize) continue;
        final dy = text.editable.localToGlobal(Offset.zero).dy - top;
        for (final r in text.ranges) {
          for (final box in text.editable.getBoxesForSelection(
            TextSelection(baseOffset: r.start, extentOffset: r.end),
          )) {
            bands.add((top: dy + box.top, bottom: dy + box.bottom));
          }
        }
      }
      // Unread lines preceding later read words are intentional visible gaps.
      final lastRead = bands.fold<double>(
        0,
        (end, band) => math.max(end, band.bottom),
      );
      paint.color = unreadColor;
      if (!skipped) {
        for (var y = lastRead; y < size.height; y += 12) {
          canvas.drawLine(
            Offset(x, y),
            Offset(x, math.min(y + 5, size.height)),
            paint,
          );
        }
      }
      paint
        ..color = color
        ..strokeWidth = 2;
      for (final band in bands) {
        canvas.drawLine(
          Offset(x, band.top.clamp(0, size.height)),
          Offset(x, band.bottom.clamp(0, size.height)),
          paint,
        );
      }
      final active = focus();
      if (active != null) {
        final preceding = texts().any(
          (t) =>
              t.editable == active.editable &&
              t.ranges.any((r) => r.end == active.offset),
        );
        if (active.offset == 0 || preceding) {
          final caret = active.editable.getLocalRectForCaret(
            TextPosition(offset: active.offset),
          );
          final dy = active.editable.localToGlobal(Offset.zero).dy - top;
          canvas.drawLine(
            Offset(x, active.offset == 0 ? 0 : dy + caret.top),
            Offset(x, dy + caret.center.dy),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_MarginPainter old) => true; // Geometry comes from the current RenderEditable after reflow.
}

typedef _Match = ({int index, bool english, int start, int end});
typedef _SourceBounds = ({double first, double last});

Color _readingTint(int count) => switch (count) {
  >= 3 => const Color(0xff8db2cc),
  2 => const Color(0xff6b8faa),
  _ => _readingBlue,
};

/// Pick the segment crossing the reading line, not merely the first visible
/// segment. Ignore the end-of-chapter controls and handle gaps between items.
int? readingLineIndex(
  Iterable<ItemPosition> positions,
  int count,
  double line,
) {
  final visible =
      positions
          .where(
            (p) =>
                p.index < count &&
                p.itemTrailingEdge > 0 &&
                p.itemLeadingEdge < 1,
          )
          .toList()
        ..sort((a, b) => a.itemLeadingEdge.compareTo(b.itemLeadingEdge));
  if (visible.isEmpty) return null;
  final crossed = visible.where((p) => p.itemLeadingEdge <= line + 1e-6);
  return (crossed.isEmpty ? visible.first : crossed.last).index;
}

List<_Match> _matches(String text, String term, int index, bool english) {
  final skip = RegExp('[\u0591-\u05bd\u05bf-\u05c7]');
  final offsets = <int>[];
  final plain = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    if (!skip.hasMatch(text[i])) {
      offsets.add(i);
      plain.write(text[i].toLowerCase());
    }
  }
  final q = term.replaceAll(skip, '').toLowerCase().trim();
  if (q.isEmpty) return [];
  offsets.add(text.length);
  return [
    for (final m in RegExp(RegExp.escape(q)).allMatches(plain.toString()))
      (
        index: index,
        english: english,
        start: offsets[m.start],
        end: offsets[m.end],
      ),
  ];
}

class _Reading extends HookConsumerWidget {
  const _Reading({
    super.key,
    required this.p,
    required this.initial,
    required this.lang,
    required this.font,
    required this.find,
    required this.close,
    required this.go,
    required this.resume,
    required this.horizon,
    required this.compact,
    required this.previous,
    required this.compactActions,
    required this.toggleHorizon,
    required this.savedOffline,
    required this.toggleOffline,
  });
  final Passage p;
  final int? initial;
  final Language lang;
  final double font;
  final bool find;
  final VoidCallback close;
  final ValueChanged<String> go;
  final Json? resume;
  final bool horizon, compact;
  final VoidCallback? previous;
  final List<Widget> compactActions;
  final VoidCallback toggleHorizon, toggleOffline;
  final bool savedOffline;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t;
    final db = ref.watch(database).value;
    final journalState = ref.watch(entries);
    final records = journalState.value ?? [];
    final pref = byKind(records, 'settings').firstOrNull;
    final auto = pref?['auto'] != false;
    final n = math.max(p.hebrew.length, p.english.length);
    final start = (initial ?? p.focus).clamp(0, math.max(0, n - 1)).toInt();
    final current = useState(start);
    final reducedMotion =
        MediaQuery.disableAnimationsOf(c) ||
        MediaQuery.accessibleNavigationOf(c);
    final reduced = useRef(reducedMotion)..value = reducedMotion;
    final timeline = useAnimationController();
    final celebration = useState<_ReadingCelebration?>(null);
    final celebrationQueue = useRef(<_ReadingCelebration>[]);
    final celebrationTimer = useRef<Timer?>(null);
    useEffect(
      () =>
          () => celebrationTimer.value?.cancel(),
      const [],
    );

    void playNextCelebration() {
      if (!c.mounted) return;
      final next = celebrationQueue.value.isEmpty
          ? null
          : celebrationQueue.value.removeAt(0);
      celebration.value = next;
      if (next == null) return;
      const duration = Duration(milliseconds: _ReadingCelebration.duration);
      if (!reduced.value) {
        timeline.value = 0;
        timeline.animateTo(1, duration: duration);
      }
      celebrationTimer.value = Timer(duration, playNextCelebration);
    }

    Future<void> saveReading(
      Future<ReadingChange> Function(Database) run, {
      bool timed = false,
    }) => writeLocal(c, ref, (db) async {
      final result = await run(db);
      if (!c.mounted) return;
      final counts = timed
          ? result.passes
          : {for (final index in result.newlyRead) index: 0};
      if (counts.isEmpty || (compact && reduced.value)) return;
      celebrationQueue.value.add(_ReadingCelebration(counts));
      if (celebration.value == null) playNextCelebration();
    });

    final focus = useState<Json?>(null);
    final controller = useMemoized(ItemScrollController.new);
    final positions = useMemoized(ItemPositionsListener.create);
    final userScrolling = useRef(false);
    final programmaticScrolling = useRef(false);
    final scrollDelta = useRef(0.0);
    final sourceBounds = useRef(<int, _SourceBounds>{});
    // A null start time indicates a pass interrupted by a large scroll step.
    final started = useRef(<int, Duration?>{});
    final lastJump = useRef<({int from, int to})?>(null);
    final read = readSegments(records, p.reference, n);
    final bookHistory = useMemoized(
      () => {
        for (final row in records)
          if (row['kind'] == 'reading-passes' && row['book'] == p.bookKey)
            row['ref']: readingHistory(row),
      },
      [records, p.bookKey],
    );
    final history = <int, ReadingHistory>{
      for (final index in read)
        index: (count: 1, lastRead: null, skimmed: false),
      ...?bookHistory[p.reference],
    };
    final bookSummary = useMemoized(() {
      final sources = {
        for (final section in bookHistory.entries)
          for (final entry in section.value.entries)
            if (entry.value.count > 0) (section.key, entry.key),
        for (final row in records)
          if (row['kind'] == 'coverage' &&
              row['book'] == p.bookKey &&
              row['ref'] != p.reference)
            for (final index
                in (row['segments'] as List? ?? []).whereType<int>())
              (row['ref'], index),
        for (final index in read) (p.reference, index),
      };
      final passes = sources.fold<int>(
        0,
        (total, source) =>
            total + (bookHistory[source.$1]?[source.$2]?.count ?? 1),
      );
      return t.bookReadingTotal(sources: sources.length, passes: passes);
    }, [records, p.reference, n, t]);
    final coverage = sectionCoverage(records, p.reference);
    final partial =
        records
                .where(
                  (r) => r['kind'] == 'coverage' && r['ref'] == p.reference,
                )
                .firstOrNull?['partial']
            as Map? ??
        {};
    final furthestRead = <int>[
      ...read,
      for (final key in partial.keys) int.tryParse('$key') ?? -1,
    ].fold<int>(-1, math.max);
    final input = useTextEditingController();
    final q = useQuery(input);
    final scope = useState(0);
    final include = useState(false);
    final cursor = useState(0);
    final page = useState(0);
    final connections = useState(false);
    final connectionsTab = useState(0);
    final companionKey = useMemoized(GlobalKey.new);
    final balanced = useState(false);
    final companionHeight = useState(_CompanionHeight.half);
    final lockedVerse = useState<int?>(null);
    final previousOverscroll = useRef(0.0);
    final leavingChapter = useRef(false);
    final stacked = compact || (connections.value && connectionsTab.value == 1);
    final readingLine = useRef(0.0);
    final viewportHeight = useRef(0.0);
    final viewport = useMemoized(GlobalKey.new);
    final textKeys = useMemoized(
      () => List.generate(n, (_) => [GlobalKey(), GlobalKey()]),
      [p],
    );
    final anchor = useRef<Json?>(
      resume ??
          {
            'index': start,
            'wordOffset': 0,
            'english':
                lang == Language.english ||
                start >= p.hebrew.length ||
                p.hebrew[start].isEmpty,
          },
    );
    final restoring = useRef(false);
    final restored = useRef(false);
    final settled = useRef<VoidCallback?>(null);
    final lastWritten = useRef<String?>(null);
    final geometry = useRef<Object?>(null);
    final wordCounts = useMemoized(
      () => [
        for (var i = 0; i < n; i++)
          [
            if (lang != Language.english && i < p.hebrew.length) p.hebrew[i],
            if (lang != Language.hebrew && i < p.english.length) p.english[i],
          ].fold(
            0,
            (sum, text) => sum + RegExp(r'\S+').allMatches(text).length,
          ),
      ],
      [p, lang],
    );
    void stopTracking() {
      started.value.clear();
      scrollDelta.value = 0;
    }

    void noteJump(int from, int to) {
      if (from + 1 < to) lastJump.value = (from: from, to: to);
    }

    RenderEditable? editableAt(int i, bool english) {
      if (i < 0 || i >= textKeys.length) return null;
      RenderEditable? found;
      void visit(RenderObject object) {
        if (object is RenderEditable) {
          found = object;
        } else {
          object.visitChildren(visit);
        }
      }

      final object = textKeys[i][english ? 1 : 0].currentContext
          ?.findRenderObject();
      if (object != null) visit(object);
      return found;
    }

    List<RenderEditable> sourceEditors(int index) => [
      for (final english in [false, true])
        if (editableAt(index, english) case final editable?)
          if (editable.hasSize &&
              (editable.text?.toPlainText().trim().isNotEmpty ?? false))
            editable,
    ];

    double? horizonY() {
      final box = viewport.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return null;
      return box
          .localToGlobal(Offset(0, box.size.height * readingLine.value))
          .dy;
    }

    double firstLineY(RenderEditable editable) => editable
        .localToGlobal(
          editable
              .getLocalRectForCaret(
                TextPosition(
                  offset: readingWordStart(editable.text!.toPlainText(), 0),
                ),
              )
              .center,
        )
        .dy;

    void showFocus(Json saved, RenderEditable? editable) {
      final text = editable?.text?.toPlainText() ?? '';
      final offset = (saved['wordOffset'] as int? ?? 0).clamp(0, text.length);
      final word = RegExp(r'\S+').matchAsPrefix(text, offset);
      final lineStart =
          editable?.getLineAtOffset(TextPosition(offset: offset)).start ?? 0;
      final before =
          editable?.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: lineStart),
          ) ??
          [];
      final box = viewport.currentContext?.findRenderObject() as RenderBox?;
      final next = {
        ...saved,
        'end': word?.end ?? offset,
        'word': word?.group(0)?.replaceAll(RegExp(r'[.,:"()״׳]'), '') ?? '',
        'line': before.map((b) => b.top.round()).toSet().length + 1,
        if (editable != null && box != null)
          'y':
              editable
                  .localToGlobal(
                    editable
                        .getLocalRectForCaret(TextPosition(offset: offset))
                        .center,
                  )
                  .dy -
              box.localToGlobal(Offset.zero).dy,
      };
      if (focus.value.toString() != next.toString()) focus.value = next;
    }

    void captureAnchor() {
      if (restoring.value) return;
      final y = horizonY();
      if (y == null) return;
      final editors = sourceEditors(current.value);
      if (editors.isEmpty) return;
      // In bilingual mode the reading line can be in either language.
      final editable =
          editors
              .where((e) => e.localToGlobal(Offset.zero).dy <= y)
              .lastOrNull ??
          editors.first;
      final english = editable == editableAt(current.value, true);
      final point = editable.globalToLocal(
        Offset(
          // Hit inside the visual line, not at its bidi boundary. A hit
          // exactly on the RTL leading edge can have upstream affinity and
          // resolve to the previous wrapped line.
          editable.localToGlobal(Offset.zero).dx + editable.size.width / 2,
          y,
        ),
      );
      final line = editable.getLineAtOffset(
        editable.getPositionForPoint(
          editable.localToGlobal(
            Offset(
              point.dx,
              point.dy
                  .clamp(0, math.max(0, editable.size.height - 1))
                  .toDouble(),
            ),
          ),
        ),
      );
      final text = editable.text?.toPlainText() ?? '';
      final offset = readingWordStart(text, line.start);
      anchor.value = {
        'index': current.value,
        'wordOffset': offset,
        'english': english,
        if (point.dy >= editable.size.height) 'pastText': text.length,
      };
      if (!compact) showFocus(anchor.value!, editable);
    }

    void restoreAnchor(Json saved) {
      if (!controller.isAttached) return;
      stopTracking();
      restoring.value = true;
      final i = (saved['index'] as int? ?? start).clamp(0, n - 1);
      controller.jumpTo(index: i, alignment: readingLine.value);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!c.mounted) return;
        final preferred = editableAt(i, saved['english'] == true);
        final editors = sourceEditors(i);
        final editable = editors.contains(preferred)
            ? preferred
            : editors.firstOrNull;
        final english = editable == editableAt(i, true);
        final targetY = horizonY();
        final ctx = textKeys[i][english ? 1 : 0].currentContext;
        final offset =
            (editable == preferred ? saved['wordOffset'] as int? ?? 0 : 0)
                .clamp(0, editable?.text?.toPlainText().length ?? 0);
        if (editable != null && targetY != null && ctx != null) {
          final caret = editable.getLocalRectForCaret(
            TextPosition(offset: offset),
          );
          final delta = editable.localToGlobal(caret.center).dy - targetY;
          final scrollable = Scrollable.maybeOf(ctx)?.position;
          if (scrollable != null) {
            scrollable.jumpTo(
              (scrollable.pixels + delta).clamp(
                scrollable.minScrollExtent,
                scrollable.maxScrollExtent,
              ),
            );
          }
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!c.mounted) return;
          restoring.value = false;
          restored.value = true;
          // Keep the canonical word, even if a wider line now starts earlier.
          // Repeated rotations must not gradually move the saved position back.
          final aligned = {
            'index': i,
            'wordOffset': offset,
            'english': english,
          };
          anchor.value = aligned;
          if (editable == null) {
            captureAnchor();
          } else {
            if (!compact) showFocus(aligned, editable);
            if (auto &&
                !find &&
                editable == editors.first &&
                offset == readingWordStart(editable.text!.toPlainText(), 0) &&
                ((horizonY() ?? 0) - firstLineY(editable)).abs() <= 1) {
              started.value[i] = WidgetsBinding.instance.currentFrameTimeStamp;
            }
          }
          settled.value?.call();
        });
      });
    }

    final selection =
        useState<
          ({
            String text,
            String source,
            int index,
            int start,
            int end,
            bool english,
            VoidCallback clear,
          })?
        >(null);
    final selectionEpoch = useState(0);
    final book = ref
        .watch(catalog)
        .value
        ?.where((b) => b.title == p.bookKey)
        .firstOrNull;
    final matches = useMemoized(
      () => [
        if (find && scope.value == 0 && q.isNotEmpty)
          for (var i = 0; i < n; i++) ...[
            if (i < p.hebrew.length) ..._matches(p.hebrew[i], q, i, false),
            if (include.value && i < p.english.length)
              ..._matches(p.english[i], q, i, true),
          ],
      ],
      [find, scope.value, q, include.value, p],
    );
    void scroll(int i) {
      if (controller.isAttached) {
        noteJump(current.value, i);
        stopTracking();
        userScrolling.value = false;
        controller.jumpTo(index: i, alignment: readingLine.value);
      }
    }

    void startAt(int index) {
      noteJump(current.value, index);
      userScrolling.value = false;
      restoreAnchor({
        'index': index,
        'wordOffset': 0,
        'english': lang == Language.english,
      });
    }

    Future<void> openReadingMap() async {
      final index = await sheet<int>(
        c,
        _ReadingMap(
          passage: p,
          current: current.value,
          history: history,
          read: read,
          available: wordCounts.map((count) => count > 0).toList(),
          jump: lastJump.value,
          bookSummary: bookSummary,
        ),
      );
      if (c.mounted && index != null) startAt(index);
    }

    Future<void> resetProgress() async {
      final confirmed = await showDialog<bool>(
        context: c,
        builder: (context) => AlertDialog(
          content: Text(
            t.resetReadingPrompt(section: he(c) ? p.heReference : p.reference),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(t.resetReading),
            ),
          ],
        ),
      );
      if (!c.mounted || confirmed != true) return;
      stopTracking();
      await writeLocal(c, ref, (db) async {
        await resetReadingProgress(db, p);
        if (!c.mounted) return;
        celebrationTimer.value?.cancel();
        celebrationQueue.value.clear();
        timeline.stop();
        celebration.value = null;
        lastJump.value = null;
        startAt(0);
      });
    }

    useEffect(() {
      cursor.value = 0;
      page.value = 0;
      if (matches.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (c.mounted) scroll(matches.first.index);
        });
      }
      return null;
    }, [matches, q, scope.value]);
    useEffect(() {
      if (!auto || find) stopTracking();
      return null;
    }, [auto, find]);
    useEffect(() {
      if (n == 0) return null;
      Timer? timer;
      final storage = db;
      void persist({bool capture = false}) {
        if (storage == null ||
            !journalState.hasValue ||
            !restored.value ||
            restoring.value) {
          return;
        }
        if (capture) captureAnchor();
        final saved = anchor.value;
        final signature =
            '${current.value}/${saved?['wordOffset']}/${saved?['english']}';
        if (lastWritten.value == signature) return;
        lastWritten.value = signature;
        recordVisit(
          storage,
          p,
          current.value,
          wordOffset: saved?['index'] == current.value
              ? (saved?['wordOffset'] as int?)
              : null,
          english: saved?['english'] == true,
        ).catchError((Object error) {
          lastWritten.value = null;
          if (c.mounted) {
            ScaffoldMessenger.of(c)
                .showSnackBar(SnackBar(content: Text(t.saveError)));
          }
        });
      }

      void update() {
        if (restoring.value) return;
        final visible =
            positions.itemPositions.value
                .where((v) => v.itemTrailingEdge > 0 && v.itemLeadingEdge < 1)
                .toList()
              ..sort((a, b) => a.index.compareTo(b.index));
        if (visible.isEmpty) return;
        final i = readingLineIndex(visible, n, readingLine.value) ?? n - 1;
        final previousAnchor = anchor.value;
        if (programmaticScrolling.value) noteJump(current.value, i);
        if (current.value != i) {
          current.value = i;
          timer?.cancel();
          timer = Timer(const Duration(milliseconds: 400), persist);
        }
        final delta = scrollDelta.value;
        scrollDelta.value = 0;
        if (delta != 0 ||
            programmaticScrolling.value ||
            anchor.value?['index'] != i) {
          captureAnchor();
        }
        final nextAnchor = anchor.value;
        final y = horizonY();
        final bounds = <int, _SourceBounds>{};
        if (y != null) {
          for (final item in visible) {
            final editors = sourceEditors(item.index);
            if (editors.isEmpty) continue;
            final last = editors.last;
            bounds[item.index] = (
              first: firstLineY(editors.first) - y,
              last: last.localToGlobal(Offset(0, last.size.height)).dy - y,
            );
          }
        }
        final previousBounds = sourceBounds.value;
        sourceBounds.value = bounds;
        final passes = <int, bool>{};
        if (auto && !find && delta != 0) {
          final now = WidgetsBinding.instance.currentFrameTimeStamp;
          final starts = started.value;
          for (final index in {...bounds.keys, ...previousBounds.keys}) {
            final previous = previousBounds[index];
            final measured = bounds[index];
            // An item can leave the layout cache during a fling. Translate its
            // last measured edges by the actual scroll movement in that case.
            final after =
                measured ??
                (first: previous!.first - delta, last: previous.last - delta);
            final before =
                previous ??
                (first: after.first + delta, last: after.last + delta);
            if (delta < 0) {
              if (after.first >= -.5) starts.remove(index);
              continue;
            }
            if (before.first >= -.5 && after.first <= .5) {
              starts.putIfAbsent(index, () => now);
            }
            if (starts.containsKey(index) && delta > viewportHeight.value) {
              starts[index] = null;
            }
            if (after.last <= 0 &&
                before.last > 0 &&
                starts.containsKey(index)) {
              final began = starts.remove(index);
              passes[index] =
                  began != null &&
                  timedReadingPass(now - began, wordCounts[index]);
            }
          }
        }

        Json intervalEnd(Json point) => {
          ...point,
          'wordOffset': point['pastText'] ?? point['wordOffset'],
        };
        if (compact) {
          if (passes.isNotEmpty) {
            saveReading(
              (db) => recordReadingPasses(db, p, passes),
              timed: true,
            );
          }
        } else if (auto &&
            !find &&
            delta > 0 &&
            previousAnchor != null &&
            nextAnchor != null &&
            (passes.isNotEmpty ||
                previousAnchor['index'] != nextAnchor['index'] ||
                previousAnchor['english'] != nextAnchor['english'] ||
                (intervalEnd(previousAnchor)['wordOffset'] as int) <
                    (intervalEnd(nextAnchor)['wordOffset'] as int))) {
          saveReading(
            (db) => markReadingInterval(
              db,
              p,
              intervalEnd(previousAnchor),
              intervalEnd(nextAnchor),
              passes: passes,
              skipUnobserved: true,
            ),
            timed: true,
          );
        }
        if (delta != 0) {
          timer?.cancel();
          timer = Timer(const Duration(milliseconds: 400), persist);
        }
      }

      settled.value = () {
        update();
        persist();
      };
      final lifecycle = AppLifecycleListener(
        onInactive: () {
          stopTracking();
          persist();
        },
      );
      positions.itemPositions.addListener(update);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (c.mounted) update();
      });
      return () {
        positions.itemPositions.removeListener(update);
        lifecycle.dispose();
        timer?.cancel();
        persist(capture: false);
        settled.value = null;
      };
    }, [db, auto, p, journalState.hasValue, find, wordCounts, compact]);
    void move(int delta) {
      if (matches.isEmpty) return;
      cursor.value = (cursor.value + delta) % matches.length;
      scroll(matches[cursor.value].index);
    }

    void commentary(int i) {
      if (current.value != i) {
        current.value = i;
        if (connections.value) {
          startAt(i);
        } else {
          anchor.value = {
            'index': i,
            'wordOffset': 0,
            'english': lang == Language.english,
          };
        }
      }
      if (!connections.value ||
          companionHeight.value == _CompanionHeight.peek) {
        companionHeight.value = _CompanionHeight.half;
      }
      connections.value = true;
    }

    void toggleTracking() => writeLocal(
      c,
      ref,
      (db) => putEntry(db, 'settings', 'reader', {...?pref, 'auto': !auto}),
    );

    void markThrough() {
      if (compact) {
        saveReading(
          (db) => setSegmentsRead(
            db,
            p,
            Iterable<int>.generate(current.value + 1),
            true,
          ),
        );
      } else if (anchor.value case final saved?) {
        saveReading(
          (db) => markReadThrough(db, p, {
            ...saved,
            'wordOffset': saved['pastText'] ?? saved['wordOffset'],
          }),
        );
      }
    }

    void verseNote(int index) {
      final hebrew = p.hebrew.elementAtOrNull(index) ?? '';
      final english = lang == Language.english || hebrew.isEmpty;
      final text = english ? p.english.elementAtOrNull(index) ?? '' : hebrew;
      if (text.isEmpty) return;
      editAnnotation(
        c,
        ref,
        p,
        index,
        text: text,
        start: 0,
        end: text.length,
        english: english,
      );
    }

    PopupMenuItem<VoidCallback> readerAction(
      String label,
      IconData icon,
      VoidCallback run, {
      Key? key,
      bool enabled = true,
    }) => PopupMenuItem(
      key: key,
      value: run,
      enabled: enabled,
      child: Row(
        spacing: 10,
        children: [
          Icon(icon, size: 18),
          Flexible(child: Text(label)),
        ],
      ),
    );

    void previousSection() {
      if (previous == null || leavingChapter.value || find || restoring.value) {
        return;
      }
      leavingChapter.value = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (c.mounted) previous!();
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }

    bool atChapterStart() => positions.itemPositions.value.any(
      (item) =>
          item.index == 0 && item.itemLeadingEdge >= readingLine.value - .015,
    );

    void onWheel(PointerSignalEvent event) {
      if (event is PointerScrollEvent &&
          event.scrollDelta.dy < 0 &&
          atChapterStart()) {
        previousSection();
      }
    }

    final selected = matches.isEmpty
        ? null
        : matches[cursor.value.clamp(0, matches.length - 1)];
    final currentCount = history[current.value]?.count ?? 0;
    Widget readingControls() => Padding(
      padding: EdgeInsets.fromLTRB(12, stacked ? 0 : 24, 12, 10),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              key: const ValueKey('reading-controls'),
              color: tone(c, ivory).withValues(alpha: .97),
              elevation: stacked ? 0 : 8,
              shadowColor: Colors.black26,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
                side: BorderSide(
                  color: Theme.of(c).colorScheme.onSurface
                      .withValues(alpha: .1),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            t.currentPassage(
                              verse: number(c, current.value + 1),
                            ),
                            key: const ValueKey('current-passage'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        if (auto || currentCount > 0)
                          Flexible(
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: 6,
                              ),
                              child: Text(
                                currentCount == 0
                                    ? t.firstReading
                                    : t.readTimes(count: currentCount),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        if (auto &&
                            (focus.value?['word'] as String? ?? '')
                                .isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Container(
                            key: const ValueKey('current-reading-word'),
                            constraints: const BoxConstraints(maxWidth: 120),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _readingGold(c).withValues(alpha: .12),
                              border: Border.all(
                                color: _readingGold(c).withValues(alpha: .3),
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: _readingGold(c),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    focus.value?['word'] as String? ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _readingGold(c),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    FilledButton(
                      key: const ValueKey('mark-through'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _readingBlue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        textStyle: const TextStyle(fontSize: 12),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: db == null
                          ? null
                          : () {
                              final saved = anchor.value;
                              if (saved != null) {
                                saveReading(
                                  (db) => markReadThrough(db, p, {
                                    ...saved,
                                    'wordOffset':
                                        saved['pastText'] ??
                                        saved['wordOffset'],
                                  }),
                                );
                              }
                            },
                      child: Text(t.markThrough),
                    ),
                    FilterChip(
                      key: const ValueKey('automatic-reading'),
                      selected: auto,
                      avatar: Icon(
                        auto
                            ? Icons.receipt_long_outlined
                            : Icons.pan_tool_outlined,
                        size: 14,
                        color: auto ? _readingGold(c) : null,
                      ),
                      label: Text(auto ? t.automatic : t.manual),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        color: auto
                            ? _readingGold(c)
                            : Theme.of(c).colorScheme.onSurface,
                      ),
                      selectedColor: _readingGold(c).withValues(alpha: .15),
                      backgroundColor: Theme.of(c).colorScheme.onSurface
                          .withValues(alpha: .04),
                      side: BorderSide(
                        color: auto
                            ? _readingGold(c).withValues(alpha: .4)
                            : Theme.of(c).colorScheme.onSurface
                                  .withValues(alpha: .12),
                      ),
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onSelected: db == null
                          ? null
                          : (v) => writeLocal(
                              c,
                              ref,
                              (db) => putEntry(db, 'settings', 'reader', {
                                ...?pref,
                                'auto': v,
                              }),
                            ),
                    ),
                    TextButton(
                      onPressed: db == null ? null : resetProgress,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                      child: Text(t.resetReading),
                    ),
                  ],
                ),
              ),
            ),
            if (!stacked && viewportHeight.value > 300) ...[
              const SizedBox(height: 8),
              Text(
                t.markerHint,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(c).colorScheme.onSurface
                      .withValues(alpha: .45),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    Widget article() => Stack(
      key: viewport,
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.depth != 0) return false;
            if (compact &&
                notification is OverscrollNotification &&
                notification.dragDetails != null &&
                notification.overscroll < 0 &&
                positions.itemPositions.value.any((item) => item.index == 0)) {
              previousOverscroll.value -= notification.overscroll;
              if (previousOverscroll.value >= 36) previousSection();
            }
            if (notification is ScrollStartNotification &&
                notification.dragDetails != null) {
              userScrolling.value = true;
            }
            if (notification is ScrollStartNotification &&
                notification.dragDetails == null &&
                !userScrolling.value &&
                !restoring.value) {
              programmaticScrolling.value = true;
              stopTracking();
            }
            if (notification is UserScrollNotification &&
                notification.direction != ScrollDirection.idle) {
              userScrolling.value = true;
              programmaticScrolling.value = false;
            }
            if (notification is ScrollUpdateNotification &&
                userScrolling.value &&
                !restoring.value) {
              scrollDelta.value += notification.scrollDelta ?? 0;
            }
            if (notification is ScrollEndNotification) {
              previousOverscroll.value = 0;
              // ItemPositionsListener reports after layout, which can be
              // later than ScrollEnd for a short drag or wheel tick.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!c.mounted) return;
                settled.value?.call();
                userScrolling.value = false;
                programmaticScrolling.value = false;
              });
            }
            return false;
          },
          child: ScrollablePositionedList.builder(
            key: const ValueKey('reader-scroll'),
            itemScrollController: controller,
            itemPositionsListener: positions,
            physics: compact ? const ClampingScrollPhysics() : null,
            initialScrollIndex: current.value,
            initialAlignment: 0,
            padding:
                (compact ? const EdgeInsets.symmetric(horizontal: 6) : inset)
                    .copyWith(
                      top: viewportHeight.value * readingLine.value,
                      bottom: math.max(
                        140,
                        viewportHeight.value * (1 - readingLine.value),
                      ),
                    ),
            itemCount: n + 1,
            itemBuilder: (_, i) {
              if (i == n) {
                return Column(
                  children: [
                    if (n == 0 ||
                        lang == Language.hebrew &&
                            p.hebrew.every((s) => s.isEmpty) ||
                        lang == Language.english &&
                            p.english.every((s) => s.isEmpty))
                      empty(t.missing),
                    Text(
                      [
                        t.source,
                        he(c) ? p.heVersions : p.versions,
                      ].where((s) => s.isNotEmpty).join(' · '),
                    ),
                    Wrap(
                      children: [
                        if (!compact && p.previous != null)
                          TextButton(
                            onPressed: () => go(p.previous!),
                            child: Text(t.previous),
                          ),
                        if (n > 0)
                          TextButton.icon(
                            onPressed: () =>
                                saveReading((db) => finishSection(db, p)),
                            icon: const Icon(Icons.done),
                            label: Text(t.markRead),
                          ),
                        if (p.next != null)
                          TextButton(
                            onPressed: () => go(p.next!),
                            child: Text(t.next),
                          ),
                      ],
                    ),
                  ],
                );
              }
              final event = celebration.value;
              final motion =
                  reducedMotion || event?.counts.containsKey(i) != true
                  ? null
                  : _SourceReadingMotion(timeline, event!, i);
              final count = history[i]?.count ?? 0;
              final skimmed = history[i]?.skimmed == true && !read.contains(i);
              final annotated = byKind(records, 'annotation').any(
                (r) =>
                    r['ref'] == p.reference &&
                    r['index'] == i &&
                    (r['note'] as String? ?? '').isNotEmpty,
              );
              Widget passageText(String s, bool en) {
                final spans = <InlineSpan>[];
                final ranges = readWordRanges(records, p, i, en);
                final tracked =
                    !compact &&
                    auto &&
                    focus.value?['index'] == i &&
                    (focus.value?['english'] == true) == en;
                final focusStart = tracked
                    ? (focus.value?['wordOffset'] as int? ?? 0).clamp(
                        0,
                        s.length,
                      )
                    : 0;
                final focusEnd = tracked
                    ? (focus.value?['end'] as int? ?? 0).clamp(0, s.length)
                    : 0;
                final highlights = byKind(records, 'annotation')
                    .where(
                      (r) =>
                          r['ref'] == p.reference &&
                          r['index'] == i &&
                          (r['english'] == true) == en &&
                          r['start'] is int &&
                          r['end'] is int &&
                          (r['start'] as int) >= 0 &&
                          (r['end'] as int) <= s.length &&
                          (r['end'] as int) > (r['start'] as int) &&
                          s.substring(r['start'] as int, r['end'] as int) ==
                              r['excerpt'],
                    )
                    .toList();
                final found = matches
                    .where((m) => m.index == i && m.english == en)
                    .toList();
                final boundaries = <int>{
                  0,
                  s.length,
                  for (final r in highlights) ...[
                    r['start'] as int,
                    r['end'] as int,
                  ],
                  for (final m in found) ...[m.start, m.end],
                  for (final r in ranges) ...[
                    r.start.clamp(0, s.length),
                    r.end.clamp(0, s.length),
                  ],
                  if (tracked) ...[focusStart, focusEnd],
                }.toList()..sort();
                for (var b = 0; b < boundaries.length - 1; b++) {
                  final start = boundaries[b], end = boundaries[b + 1];
                  final mark = highlights
                      .where(
                        (r) =>
                            (r['start'] as int) <= start &&
                            (r['end'] as int) >= end,
                      )
                      .firstOrNull;
                  final match = found
                      .where((m) => m.start <= start && m.end >= end)
                      .firstOrNull;
                  final wasRead = ranges.any(
                    (r) => r.start <= start && r.end >= end,
                  );
                  final focused =
                      tracked &&
                      start >= focusStart &&
                      start < focusEnd &&
                      end <= focusEnd;
                  spans.add(
                    TextSpan(
                      text: s.substring(start, end),
                      style: TextStyle(
                        backgroundColor: match != null
                            ? (match == selected
                                  ? const Color(0xffe6ad40)
                                  : const Color(0xfff5e1a3))
                            : mark != null
                            ? tone(c, _noteTints[_noteColor(mark)])
                            : focused
                            ? _readingGold(c).withValues(alpha: .18)
                            : null,
                        color: match != null
                            ? ink
                            : focused
                            ? _readingGold(c)
                            : mark != null
                            ? tone(c, ink)
                            : wasRead
                            ? Theme.of(c).colorScheme.onSurface
                                  .withValues(alpha: .64)
                            : null,
                        decoration: focused ? TextDecoration.underline : null,
                        decorationColor: _readingGold(c).withValues(alpha: .6),
                        decorationThickness: 1.5,
                      ),
                    ),
                  );
                }
                final text = KeyedSubtree(
                  key: textKeys[i][en ? 1 : 0],
                  child: SelectableText.rich(
                    TextSpan(children: spans),
                    key: ValueKey('verse-$i-$en-${selectionEpoch.value}'),
                    textDirection: en ? TextDirection.ltr : TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: en ? 'Source Serif' : hebrewFont(s),
                      fontSize: en ? font * .82 : font,
                      height: compact ? 1.53 : 2.05,
                    ),
                    onTap: () => commentary(i),
                    onSelectionChanged: (range, cause) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!c.mounted) return;
                        if (!range.isValid || range.isCollapsed) {
                          if (selection.value?.index == i &&
                              selection.value?.english == en) {
                            selection.value = null;
                          }
                          return;
                        }
                        selection.value = (
                          text: range.textInside(s),
                          source: he(c)
                              ? '${p.heReference}:${number(c, i + 1)}'
                              : p.segmentRef(i),
                          index: i,
                          start: range.start,
                          end: range.end,
                          english: en,
                          clear: () {
                            selection.value = null;
                            selectionEpoch.value++;
                          },
                        );
                      });
                    },
                    contextMenuBuilder: (ctx, editable) {
                      final range = editable.textEditingValue.selection;
                      if (!range.isValid || range.isCollapsed) {
                        return const SizedBox.shrink();
                      }
                      final text = range.textInside(s);
                      void clear() {
                        editable.hideToolbar();
                        editable.userUpdateTextEditingValue(
                          editable.textEditingValue.copyWith(
                            selection: TextSelection.collapsed(
                              offset: range.end,
                            ),
                          ),
                          SelectionChangedCause.toolbar,
                        );
                        selection.value = null;
                      }

                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (c.mounted && selection.value?.text != text) {
                          selection.value = (
                            text: text,
                            index: i,
                            start: range.start,
                            end: range.end,
                            english: en,
                            source: he(c)
                                ? '${p.heReference}:${number(c, i + 1)}'
                                : p.segmentRef(i),
                            clear: clear,
                          );
                        }
                      });
                      return Theme(
                        data: Theme.of(ctx).copyWith(
                          colorScheme: Theme.of(ctx).colorScheme.copyWith(
                            surface: actionColor(ctx),
                            onSurface: Colors.white,
                          ),
                        ),
                        child: AdaptiveTextSelectionToolbar.buttonItems(
                          anchors: editable.contextMenuAnchors,
                          buttonItems: [
                            ContextMenuButtonItem(
                              label: t.selectionNote,
                              onPressed: () {
                                clear();
                                editAnnotation(
                                  c,
                                  ref,
                                  p,
                                  i,
                                  text: text,
                                  start: range.start,
                                  end: range.end,
                                  english: en,
                                );
                              },
                            ),
                            ContextMenuButtonItem(
                              label: t.highlight,
                              onPressed: () {
                                clear();
                                writeLocal(
                                  c,
                                  ref,
                                  (db) => saveAnnotation(
                                    db,
                                    p,
                                    i,
                                    text: text,
                                    note: '',
                                    color: 0,
                                    group: '',
                                    start: range.start,
                                    end: range.end,
                                    english: en,
                                  ),
                                );
                              },
                            ),
                            ContextMenuButtonItem(
                              label: t.commentaries,
                              onPressed: () {
                                clear();
                                commentary(i);
                              },
                            ),
                            ContextMenuButtonItem(
                              label: t.copyText,
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: text));
                                clear();
                              },
                            ),
                            ContextMenuButtonItem(
                              label: t.shareText,
                              onPressed: () async {
                                final box =
                                    ctx.findRenderObject() as RenderBox?;
                                final origin = box == null
                                    ? null
                                    : box.localToGlobal(Offset.zero) & box.size;
                                clear();
                                try {
                                  await SharePlus.instance.share(
                                    ShareParams(
                                      text:
                                          '$text\n${p.segmentRef(i)}\nhttps://www.sefaria.org/${Uri.encodeComponent(p.segmentRef(i).replaceAll(' ', '_'))}',
                                      sharePositionOrigin: origin,
                                    ),
                                  );
                                } catch (_) {
                                  if (c.mounted) {
                                    ScaffoldMessenger.of(c).showSnackBar(
                                      SnackBar(content: Text(t.saveError)),
                                    );
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
                return compact && motion != null
                    ? _CompactTextGlint(
                        motion: motion,
                        gold: _readingGold(c),
                        child: text,
                      )
                    : text;
              }

              final card = AnimatedContainer(
                key: ValueKey('passage-$i'),
                duration: reducedMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                margin: EdgeInsets.only(bottom: compact ? 3 : 16),
                padding: EdgeInsets.symmetric(vertical: compact ? 4 : 12),
                decoration: BoxDecoration(
                  color: compact
                      ? current.value == i
                            ? (isDark(c)
                                  ? const Color(0xff263342)
                                  : const Color(0xffe6eef7))
                            : null
                      : !connections.value
                      ? auto && current.value == i
                            ? Theme.of(c).colorScheme.onSurface
                                  .withValues(alpha: .025)
                            : null
                      : current.value == i
                      ? tone(c, const Color(0xffe3e8ee))
                      : null,
                  borderRadius: BorderRadius.circular(compact ? 7 : 12),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (compact)
                        _CompactVerseMarker(
                          index: i,
                          count: read.contains(i) ? math.max(count, 1) : 0,
                          current: current.value == i,
                          skimmed: skimmed,
                          motion: motion,
                          toggle: db == null
                              ? null
                              : () => saveReading(
                                  (db) => setSegmentsRead(db, p, [i], null),
                                ),
                        )
                      else
                        _PassageMargin(
                          index: i,
                          read: read.contains(i),
                          skipped: !read.contains(i) && furthestRead > i,
                          skimmed: history[i]?.skimmed == true,
                          count: history[i]?.count ?? 0,
                          motion: motion,
                          current: current.value == i,
                          focus: () {
                            if (!auto ||
                                focus.value?['index'] != i ||
                                read.contains(i)) {
                              return null;
                            }
                            final editable = editableAt(
                              i,
                              focus.value?['english'] == true,
                            );
                            if (editable == null) return null;
                            return (
                              editable: editable,
                              offset: focus.value?['wordOffset'] as int? ?? 0,
                            );
                          },
                          texts: () => [
                            for (final en in [false, true])
                              if (editableAt(i, en) case final editable?)
                                (
                                  editable: editable,
                                  ranges: readWordRanges(records, p, i, en),
                                ),
                          ],
                          toggle: db == null
                              ? null
                              : (point) {
                                  for (final en in [false, true]) {
                                    final editable = editableAt(i, en);
                                    if (editable == null) continue;
                                    final top = editable.localToGlobal(
                                      Offset.zero,
                                    );
                                    if (point.dy < top.dy ||
                                        point.dy >=
                                            top.dy + editable.size.height) {
                                      continue;
                                    }
                                    final line = editable.getLineAtOffset(
                                      editable.getPositionForPoint(
                                        Offset(
                                          top.dx + editable.size.width / 2,
                                          point.dy,
                                        ),
                                      ),
                                    );
                                    saveReading(
                                      (db) => setWordsRead(
                                        db,
                                        p,
                                        i,
                                        en,
                                        line.start,
                                        line.end,
                                        null,
                                      ),
                                    );
                                    return;
                                  }
                                  // The passage heading still toggles it all.
                                  saveReading(
                                    (db) => setSegmentsRead(db, p, [i], null),
                                  );
                                },
                        ),
                      if (compact)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(end: 5),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    top: 7,
                                    end: 7,
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        number(c, i + 1),
                                        style: TextStyle(
                                          color: _readingGold(c),
                                          fontSize: 11,
                                        ),
                                      ),
                                      if (annotated)
                                        Semantics(
                                          label: t.myNotes,
                                          child: const Icon(
                                            Icons.circle,
                                            size: 6,
                                            color: Color(0xff7299b8),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if ((lang != Language.english || find) &&
                                          i < p.hebrew.length)
                                        passageText(p.hebrew[i], false),
                                      if ((lang != Language.hebrew ||
                                              find && include.value) &&
                                          i < p.english.length)
                                        passageText(p.english[i], true),
                                      if (skimmed)
                                        Align(
                                          alignment:
                                              AlignmentDirectional.centerStart,
                                          child: Text(
                                            t.skimmed,
                                            key: ValueKey('source-skimmed-$i'),
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: _readingGold(c),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Wrap(
                                spacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    number(c, i + 1),
                                    style: TextStyle(
                                      color: _readingGold(c),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if ((history[i]?.count ?? 0) > 0)
                                    Text(
                                      t.readTimes(count: history[i]!.count),
                                      key: ValueKey('source-reading-count-$i'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark(c)
                                            ? _readingTint(history[i]!.count)
                                            : _readingBlue,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    )
                                  else if (history[i]?.skimmed == true &&
                                      !read.contains(i))
                                    Text(
                                      t.skimmed,
                                      key: ValueKey('source-skimmed-$i'),
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  if (auto && focus.value?['index'] == i)
                                    Container(
                                      key: ValueKey('reading-line-badge-$i'),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _readingGold(c)
                                            .withValues(alpha: .15),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        t.readingLineNumber(
                                          line:
                                              focus.value?['line'] as int? ?? 1,
                                        ),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: _readingGold(c),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              if ((lang != Language.english || find) &&
                                  i < p.hebrew.length)
                                passageText(p.hebrew[i], false),
                              if ((lang != Language.hebrew ||
                                      find && include.value) &&
                                  i < p.english.length)
                                passageText(p.english[i], true),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: t.newNote,
                                    onPressed: () {
                                      final en =
                                          lang == Language.english ||
                                          (i >= p.hebrew.length ||
                                              p.hebrew[i].isEmpty);
                                      final text = en
                                          ? (i < p.english.length
                                                ? p.english[i]
                                                : '')
                                          : p.hebrew[i];
                                      if (text.isNotEmpty) {
                                        editAnnotation(
                                          c,
                                          ref,
                                          p,
                                          i,
                                          text: text,
                                          start: 0,
                                          end: text.length,
                                          english: en,
                                        );
                                      }
                                    },
                                    icon: Icon(
                                      byKind(records, 'annotation').any(
                                            (r) =>
                                                r['ref'] == p.reference &&
                                                r['index'] == i,
                                          )
                                          ? Icons.mode_comment
                                          : Icons.mode_comment_outlined,
                                      size: 18,
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: t.bookmarkSource,
                                    onPressed: () => editMark(c, ref, p, i),
                                    icon: const Icon(
                                      Icons.bookmark_add_outlined,
                                      size: 18,
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: t.commentaries,
                                    onPressed: () => commentary(i),
                                    icon: const Icon(
                                      Icons.forum_outlined,
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
              return CustomPaint(
                foregroundPainter: motion == null
                    ? null
                    : _ReadingFlare(
                        motion,
                        _readingGold(c),
                        margin: false,
                        compact: compact,
                      ),
                child: card,
              );
            },
          ),
        ),
        if (n > 0 && horizon && (compact || auto))
          Positioned(
            top: readingLine.value * viewportHeight.value,
            left: compact ? 0 : 20,
            right: compact ? 0 : 20,
            child: IgnorePointer(
              child: Container(
                key: const ValueKey('reading-horizon'),
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: he(c) ? Alignment.centerRight : Alignment.centerLeft,
                    end: he(c) ? Alignment.centerLeft : Alignment.centerRight,
                    colors: [
                      _readingGold(c).withValues(alpha: .3),
                      _readingGold(c).withValues(alpha: .1),
                      _readingGold(c).withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (n > 0 && !compact && auto)
          AnimatedPositionedDirectional(
            duration: reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 100),
            curve: Curves.easeOut,
            start: 35,
            top:
                ((focus.value?['y'] as num?)?.toDouble() ??
                    readingLine.value * viewportHeight.value) -
                5,
            child: IgnorePointer(
              child: Container(
                key: const ValueKey('reading-line'),
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: _readingGold(c),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _readingGold(c).withValues(alpha: .55),
                      spreadRadius: 2,
                      blurRadius: 12,
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (n > 0 && !compact && (!stacked || celebration.value != null))
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (celebration.value case final event?)
                  IgnorePointer(
                    child: _ReadingToast(
                      event,
                      reducedMotion ? null : timeline,
                    ),
                  ),
                if (!stacked)
                  Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Theme.of(c).scaffoldBackgroundColor
                                      .withValues(alpha: 0),
                                  Theme.of(c).scaffoldBackgroundColor
                                      .withValues(alpha: .95),
                                  Theme.of(c).scaffoldBackgroundColor,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      readingControls(),
                    ],
                  ),
              ],
            ),
          ),
      ],
    );
    return Column(
      children: [
        if (compact)
          _CompactReaderBar(
            key: const ValueKey('compact-reader-bar'),
            title: he(c) ? p.heReference : p.reference,
            read: read.length,
            total: n,
            coverage: coverage,
            tracking: auto,
            jump: n == 0 ? () => jump(c, book: p.bookKey) : openReadingMap,
            actions: compactActions,
            motion: celebration.value == null ? null : timeline,
            reduced: reducedMotion,
            menu: [
              readerAction(
                auto ? t.automatic : t.manual,
                Icons.track_changes,
                toggleTracking,
                enabled: db != null,
              ),
              readerAction(
                horizon ? t.hideReadingHorizon : t.showReadingHorizon,
                Icons.visibility_outlined,
                toggleHorizon,
              ),
              readerAction(
                t.markThrough,
                Icons.done_all,
                markThrough,
                key: const ValueKey('mark-through'),
                enabled: n > 0 && db != null,
              ),
              readerAction(
                '${t.readingMap} · $bookSummary',
                Icons.grid_view_rounded,
                openReadingMap,
                key: const ValueKey('reading-map'),
                enabled: n > 0,
              ),
              readerAction(
                t.bookmarkSource,
                Icons.bookmark_add_outlined,
                () => editMark(c, ref, p, current.value),
                enabled: n > 0 && db != null,
              ),
              readerAction(
                t.resetReading,
                Icons.restart_alt,
                resetProgress,
                enabled: n > 0 && db != null,
              ),
              const PopupMenuDivider(),
              readerAction(
                t.newNote,
                Icons.note_add_outlined,
                () => verseNote(current.value),
                enabled: n > 0 && db != null,
              ),
              readerAction(
                t.myNotes,
                Icons.edit_note,
                () => push(c, NotesPage(book: p.bookKey)),
              ),
              if (_torahBooks.contains(p.bookKey))
                readerAction(
                  t.tracker.inline,
                  Icons.notes,
                  () => push(c, _InlineStudy(p.reference)),
                ),
              readerAction(
                savedOffline ? t.isSaved : t.save,
                Icons.download_outlined,
                toggleOffline,
                enabled: db != null,
              ),
              if (previous != null)
                readerAction(t.previous, Icons.arrow_back, previous!),
            ],
          ),
        if (n > 0 && !compact) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: InkWell(
              onTap: () {
                ref.read(_destination.notifier).select(4);
                Navigator.popUntil(c, (r) => r.isFirst);
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      t.passagesRead(read: read.length, total: n),
                      key: const ValueKey('chapter-read-count'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(c).colorScheme.onSurface
                            .withValues(alpha: .6),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${(coverage * 100).round()}%',
                    key: const ValueKey('chapter-read-percent'),
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontSize: 11,
                      fontFamily: 'monospace',
                      color: _readingBlue,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    bookSummary,
                    style: Theme.of(c).textTheme.bodySmall,
                  ),
                ),
                IconButton(
                  key: const ValueKey('reading-map'),
                  tooltip: t.readingMap,
                  visualDensity: VisualDensity.compact,
                  onPressed: openReadingMap,
                  icon: const Icon(Icons.grid_view_rounded, size: 19),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
            child: _ReadingProgressBar(
              coverage: coverage,
              label: t.passagesRead(read: read.length, total: n),
              motion: celebration.value == null ? null : timeline,
              reduced: reducedMotion,
            ),
          ),
        ],
        if (n > 0 && stacked && !compact) readingControls(),
        if (find)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: input,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: t.find,
                          prefixIcon: const Icon(Icons.search),
                        ),
                      ),
                    ),
                    if (scope.value == 0) ...[
                      Text(
                        '${matches.isEmpty ? 0 : cursor.value + 1}/${matches.length}',
                      ),
                      IconButton(
                        tooltip: t.previous,
                        onPressed: matches.isEmpty ? null : () => move(-1),
                        icon: const Icon(Icons.expand_less),
                      ),
                      IconButton(
                        tooltip: t.next,
                        onPressed: matches.isEmpty ? null : () => move(1),
                        icon: const Icon(Icons.expand_more),
                      ),
                    ],
                    IconButton(
                      tooltip: t.close,
                      onPressed: close,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      choices(
                        [t.inChapter, t.inBook],
                        scope.value,
                        (v) => scope.value = v,
                      ),
                      FilterChip(
                        label: Text(t.includeEn),
                        selected: include.value,
                        onSelected: (v) => include.value = v,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: find && scope.value == 1 && q.isNotEmpty
              ? ListView(
                  padding: inset,
                  children: [
                    _Hits(
                      query: (
                        term: q,
                        type: 'text',
                        paths: book?.searchPath ?? p.path,
                        exact: false,
                        chronological: false,
                        page: page.value,
                        lang: include.value ? '' : 'he',
                      ),
                      onPage: (i) => page.value = i,
                      onPick: go,
                    ),
                  ],
                )
              : LayoutBuilder(
                  builder: (_, bounds) {
                    final textFlex = balanced.value ? 1 : 2;
                    final panelFlex = balanced.value ? 1 : 3;
                    final sheetHeight = companionHeight.value.extent(
                      bounds.maxHeight,
                    );
                    final textHeight = !connections.value || !stacked
                        ? bounds.maxHeight
                        : compact
                        ? bounds.maxHeight - sheetHeight
                        : bounds.maxHeight * textFlex / (textFlex + panelFlex);
                    readingLine.value = .32;
                    viewportHeight.value = textHeight;
                    final size = (
                      bounds.maxWidth,
                      bounds.maxHeight,
                      font,
                      lang,
                      connections.value,
                      balanced.value,
                      stacked,
                      compact,
                      textHeight,
                    );
                    if (geometry.value != size && n > 0) {
                      geometry.value = size;
                      final saved = anchor.value;
                      restoring.value = true;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!c.mounted) return;
                        if (saved?['wordOffset'] is int) {
                          restoreAnchor(saved!);
                        } else {
                          restoring.value = false;
                          restored.value = true;
                          captureAnchor();
                          settled.value?.call();
                        }
                      });
                    }
                    final panel = connections.value
                        ? Material(
                            key: const ValueKey('live-connections'),
                            color: tone(c, ivory),
                            elevation: 4,
                            borderRadius: BorderRadius.circular(
                              compact ? 16 : 24,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: _Connections(
                              key: companionKey,
                              p: p,
                              index:
                                  (compact ? lockedVerse.value : null) ??
                                  current.value,
                              lang: lang,
                              tab: connectionsTab.value,
                              selectTab: (tab) => connectionsTab.value = tab,
                              height: compact ? companionHeight.value : null,
                              cycle: () => companionHeight.value =
                                  companionHeight.value.next,
                              locked: lockedVerse.value != null,
                              activeIndex: current.value,
                              toggleLock: () =>
                                  lockedVerse.value = lockedVerse.value == null
                                  ? current.value
                                  : null,
                              followCurrent: () => lockedVerse.value = null,
                              close: () {
                                if (compact) {
                                  companionHeight.value = _CompanionHeight.peek;
                                } else {
                                  connections.value = false;
                                  connectionsTab.value = 0;
                                  lockedVerse.value = null;
                                }
                              },
                              onAlongside: () {
                                if (compact) {
                                  companionHeight.value =
                                      companionHeight.value ==
                                          _CompanionHeight.full
                                      ? _CompanionHeight.half
                                      : _CompanionHeight.full;
                                } else {
                                  balanced.value = !balanced.value;
                                }
                              },
                            ),
                          )
                        : null;
                    return Flex(
                      direction: stacked ? Axis.vertical : Axis.horizontal,
                      children: [
                        Expanded(
                          flex: textFlex,
                          child: Listener(
                            onPointerSignal: compact ? onWheel : null,
                            child: article(),
                          ),
                        ),
                        if (panel != null)
                          if (compact)
                            SizedBox(
                              height: sheetHeight,
                              width: double.infinity,
                              child: panel,
                            )
                          else
                            Expanded(flex: panelFlex, child: panel),
                      ],
                    );
                  },
                ),
        ),
        if (selection.value case final selectedText?)
          Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: actionColor(c),
                  borderRadius: BorderRadius.circular(14),
                ),
                width: double.infinity,
                child: Row(
                  children: [
                    _selectionAction(t.selectionNote, Icons.edit_note, () {
                      selectedText.clear();
                      editAnnotation(
                        c,
                        ref,
                        p,
                        selectedText.index,
                        text: selectedText.text,
                        start: selectedText.start,
                        end: selectedText.end,
                        english: selectedText.english,
                      );
                    }),
                    _selectionAction(
                      t.highlight,
                      Icons.border_color_outlined,
                      () {
                        selectedText.clear();
                        writeLocal(
                          c,
                          ref,
                          (db) => saveAnnotation(
                            db,
                            p,
                            selectedText.index,
                            text: selectedText.text,
                            note: '',
                            color: 0,
                            group: '',
                            start: selectedText.start,
                            end: selectedText.end,
                            english: selectedText.english,
                          ),
                        );
                      },
                    ),
                    _selectionAction(t.commentaries, Icons.forum_outlined, () {
                      selectedText.clear();
                      commentary(selectedText.index);
                    }),
                    _selectionAction(t.copyText, Icons.copy_outlined, () {
                      Clipboard.setData(ClipboardData(text: selectedText.text));
                      selectedText.clear();
                    }),
                    _selectionAction(t.shareText, Icons.ios_share, () async {
                      final box = c.findRenderObject() as RenderBox?;
                      selectedText.clear();
                      try {
                        await SharePlus.instance.share(
                          ShareParams(
                            text:
                                '${selectedText.text}\n${selectedText.source}',
                            sharePositionOrigin: box == null
                                ? null
                                : box.localToGlobal(Offset.zero) & box.size,
                          ),
                        );
                      } catch (_) {
                        if (c.mounted) {
                          ScaffoldMessenger.of(
                            c,
                          ).showSnackBar(SnackBar(content: Text(t.saveError)));
                        }
                      }
                    }),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.selectedWords(
                          count: selectedText.text
                              .trim()
                              .split(RegExp(r'\s+'))
                              .length,
                          source: selectedText.source,
                        ),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    TextButton(
                      onPressed: selectedText.clear,
                      child: Text(t.cancelSelection),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}

String _commentText(Commentary item, Language lang) => [
  if (lang != Language.english || item.english.isEmpty) item.hebrew,
  if (lang != Language.hebrew || item.hebrew.isEmpty) item.english,
].where((s) => s.isNotEmpty).join('\n');

class _Connections extends HookConsumerWidget {
  const _Connections({
    super.key,
    required this.p,
    required this.index,
    required this.lang,
    required this.tab,
    required this.selectTab,
    required this.close,
    required this.onAlongside,
    required this.height,
    required this.cycle,
    required this.locked,
    required this.activeIndex,
    required this.toggleLock,
    required this.followCurrent,
  });
  final Passage p;
  final int index, tab;
  final Language lang;
  final ValueChanged<int> selectTab;
  final VoidCallback close, onAlongside;
  final _CompanionHeight? height;
  final int activeIndex;
  final bool locked;
  final VoidCallback cycle, toggleLock, followCurrent;

  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t;
    final source = p.segmentRef(index);
    final commentator = useState<String?>(null);
    final translation = useState<String?>(null);
    final known = useMemoized(
      () => [<String, Commentary>{}, <String, Commentary>{}],
    );
    final compact = height != null;
    final peek = height == _CompanionHeight.peek;
    final relatedResponse = compact || tab >= 2
        ? ref.watch(related(source))
        : null;
    final links = (relatedResponse?.value?['links'] as List? ?? [])
        .whereType<Map>()
        .toList();
    final topics = relatedResponse?.value?['topics'] as List? ?? [];
    final counts = compact && !peek
        ? [
            ref.watch(commentaries(source)).value?.length,
            ref.watch(targums(source)).value?.length,
            relatedResponse?.hasValue == true ? links.length : null,
            relatedResponse?.hasValue == true ? topics.length : null,
          ]
        : const <int?>[];
    final names = [t.commentaries, t.translations, t.sources, t.topics];
    String verseRef(int i) => he(c)
        ? '${p.heReference.split(' ').last}:${number(c, i + 1)}'
        : p.segmentRef(i);
    final pin = compact
        ? IconButton(
            key: const ValueKey('companion-pin'),
            tooltip: locked ? t.unpinCompanion : t.pinCompanion,
            onPressed: toggleLock,
            color: locked ? _readingGold(c) : null,
            icon: Icon(
              locked ? Icons.push_pin : Icons.push_pin_outlined,
              size: 17,
            ),
          )
        : null;

    Widget verseTexts() {
      final targum = tab == 1;
      final author = targum ? translation : commentator;
      final provider = targum ? targums(source) : commentaries(source);
      final sectionProvider = targum
          ? sectionTargums(p.reference)
          : sectionCommentaries(p.reference);
      final response = ref.watch(provider);
      final section = ref.watch(sectionProvider);
      final items = response.value ?? const <Commentary>[];
      final authors = known[tab];
      // Retain the selected work while a verse loads or has no matching text.
      for (final item in [...?section.value?.authors, ...items]) {
        authors[item.author] = item;
      }
      if (authors.isEmpty) {
        if (peek) {
          return Center(child: Text('${names[tab]} · ${verseRef(index)}'));
        }
        return asyncBody(
          response,
          (_) => empty(targum ? t.noTargums : t.noComments),
          () => ref.invalidate(provider),
        );
      }
      final available = commentatorList(authors.values.toList());
      author.value ??= commentatorList(items).firstOrNull?.author;
      final active = author.value ?? available.first.author;
      final name = _commentatorName(c, authors[active]!);
      final verse = number(c, index + 1);
      final next = section.value?.next(active, index);
      Widget? status;
      if (response.isLoading || response.hasError) {
        status = asyncBody(
          response,
          (_) => const SizedBox.shrink(),
          () => ref.invalidate(provider),
        );
      } else if (!items.any((item) => item.author == active)) {
        final missing = targum
            ? t.noTargumOnVerse(author: name, verse: verse)
            : t.noCommentOnVerse(author: name, verse: verse);
        final nextLabel = next == null
            ? null
            : targum
            ? t.nextTargumOnVerse(verse: number(c, next + 1))
            : t.nextCommentOnVerse(verse: number(c, next + 1));
        status = compact && nextLabel != null
            ? Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  '$missing · $nextLabel',
                  key: const ValueKey('no-commentary-on-verse'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              )
            : ListView(
                padding: inset,
                children: [
                  Text(missing, key: const ValueKey('no-commentary-on-verse')),
                  const SizedBox(height: 8),
                  if (nextLabel != null)
                    Text(nextLabel)
                  else if (section.isLoading)
                    Text(targum ? t.checkingTargum : t.checkingCommentary)
                  else if (section.hasError)
                    TextButton(
                      onPressed: () => ref.invalidate(sectionProvider),
                      child: Text(t.retry),
                    )
                  else
                    Text(targum ? t.noLaterTargum : t.noLaterComment),
                ],
              );
      }
      return _CommentaryReading(
        items: items,
        available: available,
        p: p,
        index: index,
        lang: lang,
        selected: active,
        select: (name) => author.value = name,
        status: status,
        onAlongside: onAlongside,
        targum: targum,
        compact: compact,
        peek: peek,
        pin: pin,
        lockedBanner: compact && locked && index != activeIndex
            ? TextButton(
                key: const ValueKey('companion-follow-current'),
                onPressed: followCurrent,
                child: Text(
                  t.companionLocked(
                    locked: verseRef(index),
                    current: verseRef(activeIndex),
                  ),
                ),
              )
            : null,
      );
    }

    return Column(
      children: [
        if (compact) _CompanionHandle(height: height!, cycle: cycle),
        if (compact && !peek)
          _CompactCompanionTabs(
            names: names,
            counts: counts,
            selected: tab,
            select: selectTab,
            close: close,
          ),
        if (!compact)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Expanded(child: textTabs(names, tab, selectTab, stretch: true)),
                IconButton(
                  tooltip: t.close,
                  onPressed: close,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
        Expanded(
          child: tab < 2
              ? verseTexts()
              : peek
              ? Center(child: Text(names[tab]))
              : asyncBody(relatedResponse!, (_) {
                  if (tab == 3) {
                    return topics.isEmpty
                        ? empty(t.noResults)
                        : ListView.builder(
                            itemCount: topics.length,
                            itemBuilder: (_, i) => ListTile(
                              title: Text(bilingual(topics[i]['title'], he(c))),
                              onTap: () =>
                                  push(c, _Topic(slug: topics[i]['topic'])),
                            ),
                          );
                  }
                  if (links.isEmpty) return empty(t.noResults);
                  return ListView.builder(
                    padding: inset,
                    itemCount: links.length,
                    itemBuilder: (_, i) {
                      final l = links[i];
                      return ListTile(
                        title: Text(
                          he(c)
                              ? l['sourceHeRef'] ?? l['sourceRef']
                              : l['sourceRef'],
                        ),
                        onTap: () {
                          if (parseTargumLink(l) case final item?) {
                            known[1][item.author] = item;
                            translation.value = item.author;
                            selectTab(1);
                          } else {
                            openText(c, l['sourceRef']);
                          }
                        },
                      );
                    },
                  );
                }, () => ref.invalidate(related(source))),
        ),
      ],
    );
  }
}
