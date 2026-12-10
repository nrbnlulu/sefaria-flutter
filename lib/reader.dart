part of 'main.dart';

enum Language { hebrew, both, english }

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
    final t = c.t;
    final provider = passage(target.value);
    final result = ref.watch(provider);
    final study = ref.watch(entries);
    final p = result.value;
    final saved =
        ref.watch(savedRefs).value?.any((r) => r.reference == p?.reference) ??
        false;
    void go(String reference) {
      target.value = reference;
      find.value = false;
    }

    return Scaffold(
      appBar: AppBar(
        bottom: p?.previous == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: shell(
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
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
            style: serif,
          ),
        ),
        actions: [
          IconButton(
            tooltip: t.myNotes,
            onPressed: p == null
                ? null
                : () => push(c, NotesPage(book: p.bookKey)),
            icon: Badge(
              isLabelVisible: _annotations(ref.watch(entries).value ?? [])
                  .any((r) => r['book'] == p?.bookKey),
              child: const Icon(Icons.edit_note),
            ),
          ),
          IconButton(
            onPressed: () => find.value = !find.value,
            tooltip: t.find,
            icon: const Icon(Icons.search),
          ),
          IconButton(
            tooltip: t.settings,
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
                          choices(
                            [t.hebrew, t.both, t.english],
                            l.value.index,
                            (v) {
                              l.value = Language.values[v];
                              lang.value = l.value;
                            },
                          ),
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
          ),
          IconButton(
            tooltip: saved ? t.isSaved : t.save,
            onPressed: p == null
                ? null
                : () => writeLocal(c, ref, (db) => setSaved(db, p, !saved)),
            icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
          ),
        ],
      ),
      body: shell(
        asyncBody(
          result,
          (data) => asyncBody(
            study,
            (rows) => _Reading(
              key: ValueKey(target.value),
              p: data,
              initial:
                  (target.value == reference ? index : null) ??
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
              lang: lang.value,
              font: font.value,
              find: find.value,
              close: () => find.value = false,
              go: go,
            ),
            () => ref.invalidate(entries),
          ),
          () => ref.invalidate(provider),
        ),
      ),
    );
  }
}

class _PassageMargin extends StatelessWidget {
  const _PassageMargin({
    required this.index,
    required this.read,
    required this.skipped,
    required this.current,
    required this.toggle,
  });
  final int index;
  final bool read, skipped, current;
  final VoidCallback? toggle;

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
      child: Tooltip(
        message: label,
        child: InkWell(
          key: ValueKey('passage-margin-$index'),
          onTap: toggle,
          child: SizedBox(
            width: 40,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MarginPainter(
                      color: read ? actionColor(c) : tone(c, line),
                      read: read,
                      skipped: skipped,
                    ),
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
  });
  final Color color;
  final bool read, skipped;
  @override
  void paint(Canvas canvas, Size size) {
    if (skipped) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = read ? 3 : 2
      ..strokeCap = StrokeCap.round;
    final x = size.width / 2;
    if (read) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    } else {
      for (var y = 0.0; y < size.height; y += 12) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x, math.min(y + 5, size.height)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MarginPainter old) =>
      old.color != color || old.read != read || old.skipped != skipped;
}

typedef _Match = ({int index, bool english, int start, int end});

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
  final crossed = visible.where((p) => p.itemLeadingEdge <= line);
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
  });
  final Passage p;
  final int? initial;
  final Language lang;
  final double font;
  final bool find;
  final VoidCallback close;
  final ValueChanged<String> go;
  final Json? resume;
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
    final controller = useMemoized(ItemScrollController.new);
    final positions = useMemoized(ItemPositionsListener.create);
    final userScrolling = useRef(false);
    final read = readSegments(records, p.reference, n);
    final input = useTextEditingController();
    final q = useQuery(input);
    final scope = useState(0);
    final include = useState(false);
    final cursor = useState(0);
    final page = useState(0);
    final connections = useState(false);
    final locked = useState<int?>(null);
    final balanced = useState(false);
    final readingLine = useRef(0.0);
    final viewportHeight = useRef(0.0);
    final viewport = useMemoized(GlobalKey.new);
    final textKeys = useMemoized(
      () => List.generate(n, (_) => [GlobalKey(), GlobalKey()]),
      [p],
    );
    final anchor = useRef<Json?>(resume);
    final restoring = useRef(false);
    final restored = useRef(false);
    final settled = useRef<VoidCallback?>(null);
    final lastWritten = useRef<String?>(null);
    final geometry = useRef<Object?>(null);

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

    void captureAnchor() {
      if (restoring.value) return;
      final box = viewport.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final y = box
          .localToGlobal(Offset(0, box.size.height * readingLine.value))
          .dy;
      var english = lang == Language.english;
      var editable = editableAt(current.value, english);
      // In bilingual mode the reading line can be in either language.
      final en = editableAt(current.value, true);
      if (en != null && en.localToGlobal(Offset.zero).dy <= y) {
        editable = en;
        english = true;
      }
      editable ??= editableAt(current.value, !english);
      if (editable == null || !editable.hasSize) return;
      english = editable == en;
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
      var offset = line.start.clamp(0, text.length);
      while (offset < text.length && text[offset].trim().isEmpty) {
        offset++;
      }
      anchor.value = {
        'index': current.value,
        'wordOffset': offset,
        'english': english,
      };
    }

    void restoreAnchor(Json saved) {
      if (!controller.isAttached) return;
      restoring.value = true;
      final i = (saved['index'] as int? ?? start).clamp(0, n - 1);
      controller.jumpTo(index: i, alignment: readingLine.value);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!c.mounted) return;
        final english = saved['english'] == true;
        final editable = editableAt(i, english);
        final box = viewport.currentContext?.findRenderObject() as RenderBox?;
        final ctx = textKeys[i][english ? 1 : 0].currentContext;
        if (editable != null && box != null && ctx != null) {
          final offset = (saved['wordOffset'] as int? ?? 0).clamp(
            0,
            editable.text?.toPlainText().length ?? 0,
          );
          final caret = editable.getLocalRectForCaret(
            TextPosition(offset: offset),
          );
          final targetY = box
              .localToGlobal(Offset(0, box.size.height * readingLine.value))
              .dy;
          final delta = editable.localToGlobal(caret.topLeft).dy - targetY;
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
          anchor.value = saved;
          if (editable == null) captureAnchor();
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
        controller.jumpTo(index: i, alignment: readingLine.value);
      }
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
        final i = readingLineIndex(visible, n, readingLine.value);
        if (i == null) return;
        if (current.value != i) {
          final previous = current.value;
          current.value = i;
          if (auto && !find && userScrolling.value && i > previous) {
            writeLocal(
              c,
              ref,
              (db) => setSegmentsRead(
                db,
                p,
                List.generate(i - previous, (j) => previous + j),
                true,
              ),
            );
          }
          timer?.cancel();
          timer = Timer(const Duration(milliseconds: 400), persist);
        }
        if (userScrolling.value || anchor.value?['index'] != i) captureAnchor();
        if (userScrolling.value) {
          timer?.cancel();
          timer = Timer(const Duration(milliseconds: 400), persist);
        }
      }

      settled.value = () {
        update();
        persist();
      };
      final lifecycle = AppLifecycleListener(
        onPause: persist,
        onInactive: persist,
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
    }, [db, auto, p, journalState.hasValue, find]);
    void move(int delta) {
      if (matches.isEmpty) return;
      cursor.value = (cursor.value + delta) % matches.length;
      scroll(matches[cursor.value].index);
    }

    void commentary(int i) {
      current.value = i;
      anchor.value = {
        'index': i,
        'wordOffset': 0,
        'english': lang == Language.english,
      };
      if (connections.value) return;
      connections.value = true;
      locked.value = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (c.mounted) scroll(i);
      });
    }

    final selected = matches.isEmpty
        ? null
        : matches[cursor.value.clamp(0, matches.length - 1)];
    Widget article() => Stack(
      key: viewport,
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.depth != 0) return false;
            if (notification is ScrollStartNotification &&
                notification.dragDetails != null) {
              userScrolling.value = true;
            }
            if (notification is UserScrollNotification &&
                notification.direction != ScrollDirection.idle) {
              userScrolling.value = true;
            }
            if (notification is ScrollEndNotification) {
              if (userScrolling.value &&
                  auto &&
                  !find &&
                  n > 0 &&
                  notification.metrics.extentAfter <= 1) {
                writeLocal(
                  c,
                  ref,
                  (db) => setSegmentsRead(db, p, [n - 1], true),
                );
              }
              // ItemPositionsListener reports after layout, which can be
              // later than ScrollEnd for a short drag or wheel tick.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!c.mounted) return;
                settled.value?.call();
                userScrolling.value = false;
              });
            }
            return false;
          },
          child: ScrollablePositionedList.builder(
            key: const ValueKey('reader-scroll'),
            itemScrollController: controller,
            itemPositionsListener: positions,
            initialScrollIndex: current.value,
            initialAlignment: 0,
            padding: inset,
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
                        if (p.previous != null)
                          TextButton(
                            onPressed: () => go(p.previous!),
                            child: Text(t.previous),
                          ),
                        if (n > 0)
                          TextButton.icon(
                            onPressed: () =>
                                writeLocal(c, ref, (d) => finishSection(d, p)),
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
              Widget passageText(String s, bool en) {
                final spans = <InlineSpan>[];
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
                  spans.add(
                    TextSpan(
                      text: s.substring(start, end),
                      style: TextStyle(
                        backgroundColor: match != null
                            ? (match == selected
                                  ? const Color(0xffe6ad40)
                                  : const Color(0xfff5e1a3))
                            : mark == null
                            ? null
                            : tone(c, _noteTints[_noteColor(mark)]),
                        color: match != null
                            ? ink
                            : mark != null
                            ? tone(c, ink)
                            : null,
                      ),
                    ),
                  );
                }
                return KeyedSubtree(
                  key: textKeys[i][en ? 1 : 0],
                  child: SelectableText.rich(
                    TextSpan(children: spans),
                    key: ValueKey('verse-$i-$en-${selectionEpoch.value}'),
                    textDirection: en ? TextDirection.ltr : TextDirection.rtl,
                    style: TextStyle(
                      color: read.contains(i)
                          ? Theme.of(c).colorScheme.onSurface
                                .withValues(alpha: .64)
                          : null,
                      fontFamily: en ? 'Source Serif' : hebrewFont(s),
                      fontSize: en ? font * .82 : font,
                      height: 1.55,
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
              }

              return Container(
                key: ValueKey('passage-$i'),
                decoration: BoxDecoration(
                  color: !connections.value
                      ? null
                      : locked.value == i
                      ? tone(c, const Color(0xfff1ebdd))
                      : current.value == i
                      ? tone(c, const Color(0xffe3e8ee))
                      : null,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _PassageMargin(
                        index: i,
                        read: read.contains(i),
                        skipped: !read.contains(i) && read.any((v) => v > i),
                        current: current.value == i,
                        toggle: db == null
                            ? null
                            : () => writeLocal(
                                c,
                                ref,
                                (db) => setSegmentsRead(db, p, [i], null),
                              ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    number(c, i + 1),
                                    style: TextStyle(
                                      color: tone(c, amber),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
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
                            if ((lang != Language.english || find) &&
                                i < p.hebrew.length)
                              passageText(p.hebrew[i], false),
                            if ((lang != Language.hebrew ||
                                    find && include.value) &&
                                i < p.english.length)
                              passageText(p.english[i], true),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (n > 0)
          PositionedDirectional(
            start: 29,
            top: readingLine.value * viewportHeight.value - 11,
            child: IgnorePointer(
              child: Container(
                key: const ValueKey('reading-line'),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: tone(c, amber),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: tone(c, amber).withValues(alpha: .18),
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.expand_more,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
    return Column(
      children: [
        if (n > 0) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: InkWell(
              onTap: () {
                ref.read(_destination.notifier).select(4);
                Navigator.popUntil(c, (r) => r.isFirst);
              },
              child: Text(
                t.passagesRead(read: read.length, total: n),
                key: const ValueKey('chapter-read-count'),
              ),
            ),
          ),
          LinearProgressIndicator(
            key: const ValueKey('chapter-coverage'),
            value: read.length / n,
            minHeight: 3,
            color: actionColor(c),
            semanticsLabel: t.passagesRead(read: read.length, total: n),
          ),
        ],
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
                    final horizontal = bounds.maxWidth > 600;
                    final textFlex = balanced.value ? 1 : 2;
                    final panelFlex = balanced.value ? 1 : 3;
                    final textHeight = !connections.value || horizontal
                        ? bounds.maxHeight
                        : bounds.maxHeight * textFlex / (textFlex + panelFlex);
                    readingLine.value =
                        math.min(76.0, textHeight * .4) / textHeight;
                    viewportHeight.value = textHeight;
                    final size = (
                      bounds.maxWidth,
                      bounds.maxHeight,
                      font,
                      lang,
                      connections.value,
                      balanced.value,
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
                    return Flex(
                      direction: horizontal ? Axis.horizontal : Axis.vertical,
                      children: [
                        Expanded(flex: textFlex, child: article()),
                        if (connections.value)
                          Expanded(
                            flex: panelFlex,
                            child: Material(
                              key: const ValueKey('live-connections'),
                              color: tone(c, ivory),
                              elevation: 4,
                              borderRadius: BorderRadius.circular(24),
                              clipBehavior: Clip.antiAlias,
                              child: _Connections(
                                p: p,
                                index: locked.value ?? current.value,
                                lang: lang,
                                following: locked.value == null,
                                toggleFollow: () => locked.value =
                                    locked.value == null ? current.value : null,
                                currentIndex: current.value,
                                showCurrent: () => locked.value = current.value,
                                close: () {
                                  connections.value = false;
                                  locked.value = null;
                                },
                                onAlongside: () =>
                                    balanced.value = !balanced.value,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
        ),
        if (n > 0)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        t.currentPassage(verse: number(c, current.value + 1)),
                        key: const ValueKey('current-passage'),
                      ),
                      FilledButton(
                        key: const ValueKey('mark-through'),
                        onPressed: db == null
                            ? null
                            : () => writeLocal(
                                c,
                                ref,
                                (db) => setSegmentsRead(
                                  db,
                                  p,
                                  List.generate(current.value + 1, (i) => i),
                                  true,
                                ),
                              ),
                        child: Text(t.markThrough),
                      ),
                      FilterChip(
                        key: const ValueKey('automatic-reading'),
                        selected: auto,
                        label: Text(auto ? t.automatic : t.manual),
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
                    ],
                  ),
                  Text(t.markerHint, style: Theme.of(c).textTheme.labelSmall),
                ],
              ),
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
    required this.p,
    required this.index,
    required this.lang,
    required this.following,
    required this.toggleFollow,
    required this.currentIndex,
    required this.showCurrent,
    required this.close,
    required this.onAlongside,
  });
  final Passage p;
  final int index;
  final Language lang;
  final bool following;
  final int currentIndex;
  final VoidCallback toggleFollow, showCurrent, close, onAlongside;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final tab = useState(0);
    final author = useState<String?>(null);
    final t = c.t;
    final source = p.segmentRef(index);
    final comments = commentaries(source);
    final rel = related(source);
    final response = ref.watch(comments);
    final sectionProvider = sectionCommentaries(p.reference);
    final section = ref.watch(sectionProvider);
    final items = response.value ?? const <Commentary>[];
    // Keep an author available even when they have nothing on the next verse,
    // or while a new segment request is loading.
    final known = useRef(<String, Commentary>{});
    for (final item in [...?section.value?.authors, ...items]) {
      known.value[item.author] = item;
    }
    useEffect(() {
      if (author.value == null && items.isNotEmpty) {
        author.value = commentatorList(items).first.author;
      }
      return null;
    }, [items]);
    final available = commentatorList(known.value.values.toList());
    final active = author.value ?? available.firstOrNull?.author;
    final currentAuthor = available
        .where((item) => item.author == active)
        .firstOrNull;
    final next = active == null ? null : section.value?.next(active, index);
    Widget? status;
    if (response.isLoading || response.hasError) {
      status = asyncBody(
        response,
        (_) => const SizedBox.shrink(),
        () => ref.invalidate(comments),
      );
    } else if (currentAuthor != null &&
        !items.any((item) => item.author == active)) {
      status = ListView(
        padding: inset,
        children: [
          Text(
            t.noCommentOnVerse(
              author: _commentatorName(c, currentAuthor),
              verse: number(c, index + 1),
            ),
            key: const ValueKey('no-commentary-on-verse'),
          ),
          const SizedBox(height: 8),
          if (next != null)
            Text(t.nextCommentOnVerse(verse: number(c, next + 1)))
          else if (section.isLoading)
            Text(t.checkingCommentary)
          else if (section.hasError)
            TextButton(
              onPressed: () => ref.invalidate(sectionProvider),
              child: Text(t.retry),
            )
          else
            Text(t.noLaterComment),
        ],
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Expanded(
                child: textTabs(
                  [t.commentaries, t.translations, t.sources, t.topics],
                  tab.value,
                  (v) => tab.value = v,
                  stretch: true,
                ),
              ),
              IconButton(
                tooltip: t.close,
                onPressed: close,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Semantics(
                identifier: 'commentary-follow-toggle',
                child: OutlinedButton.icon(
                  key: const ValueKey('commentary-follow-toggle'),
                  onPressed: toggleFollow,
                  icon: Icon(
                    following ? Icons.link : Icons.lock_outline,
                    size: 16,
                  ),
                  label: Text(
                    following ? t.followingScroll : t.lockedToVerse,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
              if (!following && currentIndex != index)
                Expanded(
                  child: TextButton(
                    key: const ValueKey('commentary-show-current'),
                    onPressed: showCurrent,
                    child: Text(
                      t.showCurrentVerse(verse: number(c, currentIndex + 1)),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: tab.value == 0
              ? available.isEmpty
                    ? asyncBody(
                        response,
                        (_) => empty(t.noComments),
                        () => ref.invalidate(comments),
                      )
                    : _CommentaryReading(
                        items: items,
                        available: available,
                        p: p,
                        index: index,
                        lang: lang,
                        selected: author.value,
                        select: (name) => author.value = name,
                        status: status,
                        onAlongside: onAlongside,
                      )
              : asyncBody(ref.watch(rel), (data) {
                  if (tab.value == 3) {
                    final topics = (data['topics'] as List? ?? []);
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
                  final links = (data['links'] as List? ?? [])
                      .where(
                        (l) =>
                            tab.value == 2 ||
                            l['category'] == 'Targum' ||
                            l['type'] == 'targum',
                      )
                      .toList();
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
                        onTap: () => openText(c, l['sourceRef']),
                      );
                    },
                  );
                }, () => ref.invalidate(rel)),
        ),
      ],
    );
  }
}
