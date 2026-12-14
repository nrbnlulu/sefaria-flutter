part of 'main.dart';

const _trackerPaper = Color(0xff1a1917);
const _trackerSurface = Color(0xff25221e);
const _trackerInk = Color(0xfff3efe6);
const _trackerMuted = Color(0xffbdb5a8);
const _trackerBorder = Color(0xff49443c);
const _trackerGold = Color(0xffc8a567);
const _trackerBlue = Color(0xff8db2cc);

class _TrackerPage extends StatelessWidget {
  const _TrackerPage({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
    data: appTheme(Brightness.dark),
    child: Scaffold(
      backgroundColor: _trackerPaper,
      appBar: AppBar(
        title: Text(title, style: serif.copyWith(fontSize: 22)),
        backgroundColor: _trackerPaper,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(top: false, child: shell(child)),
    ),
  );
}

class _VerseBlock {
  const _VerseBlock({
    required this.id,
    required this.label,
    required this.text,
    this.meta,
    this.commentary = false,
    this.folded = false,
    this.trackable = true,
  });
  final String id, label, text;
  final String? meta;
  final bool commentary, folded, trackable;
  bool get inFlow => trackable && !folded;
  Color get color => commentary ? _trackerBlue : _trackerGold;
}

class _VerseGroup {
  const _VerseGroup({
    required this.ref,
    required this.address,
    required this.blocks,
  });
  final String ref;
  final _VerseAddress address;
  final List<_VerseBlock> blocks;

  String keyFor(_VerseBlock block) => '$ref/${block.id}';
  bool complete(Map<String, ReadingHistory> history) => blocks.every(
    (b) => b.folded || (b.trackable && (history[keyFor(b)]?.count ?? 0) > 0),
  );
}

Map<String, ReadingHistory> _blockHistory(List<Json> rows, String scope) => {
  for (final row in rows)
    if (row['kind'] == 'verse-pass' && row['scope'] == scope)
      row['block'] as String: (
        count: row['count'] as int? ?? 0,
        lastRead: row['lastRead'] as int?,
        skimmed: row['skimmed'] == true,
      ),
};

enum _VersePass { read, skim, fill, toggle }

typedef _TrackedBlock = ({_VerseGroup group, _VerseBlock block});
typedef _MeasuredBlock = ({double top, double bottom});

class _VerseTracker extends ConsumerStatefulWidget {
  const _VerseTracker({
    super.key,
    required this.scope,
    required this.history,
    required this.groups,
    required this.subtitle,
    required this.summary,
    required this.header,
    required this.celebration,
    this.beforeSummary,
    this.completionLabel,
    this.attach,
    this.fold,
  });
  final String scope, subtitle, summary;
  final Map<String, ReadingHistory> history;
  final List<_VerseGroup> groups;
  final Widget header;
  final Widget? beforeSummary;
  final String? completionLabel;
  final String Function(_VerseGroup) celebration;
  final void Function(_VerseGroup)? attach;
  final void Function(_VerseGroup, _VerseBlock)? fold;

  @override
  ConsumerState<_VerseTracker> createState() => _VerseTrackerState();
}

class _VerseTrackerState extends ConsumerState<_VerseTracker> {
  final _scroll = ScrollController(keepScrollOffset: false);
  final _viewport = GlobalKey();
  final _textKeys = <String, GlobalKey>{};
  final _entered = <String, Duration>{};
  late final AppLifecycleListener _lifecycle;
  Map<String, _MeasuredBlock> _previous = {};
  Map<String, _TrackedBlock> _flow = {};
  String? _current;
  double _fraction = 0, _pixels = 0;
  bool _scheduled = false, _automatic = true;
  Timer? _celebrationTimer;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _updateFlow();
    _lifecycle = AppLifecycleListener(onInactive: _entered.clear);
    _scroll.addListener(_scheduleSample);
    _scheduleSample();
  }

  @override
  void didUpdateWidget(_VerseTracker oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateFlow();
  }

  void _updateFlow() {
    final next = {
      for (final group in widget.groups)
        for (final block in group.blocks.where((b) => b.inFlow))
          group.keyFor(block): (group: group, block: block),
    };
    final changed =
        !listEquals(next.keys.toList(), _flow.keys.toList()) ||
        next.entries.any((e) => _flow[e.key]?.block.text != e.value.block.text);
    _flow = next;
    if (!changed) return;
    _textKeys.removeWhere((key, _) => !next.containsKey(key));
    _entered.clear();
    _previous = {};
    _current = next.containsKey(_current) ? _current : null;
    _fraction = 0;
    _notice = null;
    _scheduleSample();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _scroll.dispose();
    _celebrationTimer?.cancel();
    super.dispose();
  }

  double _horizon(double height) => math.min(82, height * .27);

  void _scheduleSample() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) _sample();
    });
  }

  void _sample() {
    final viewport = _viewport.currentContext?.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize || !_scroll.hasClients) {
      return;
    }
    final height = viewport.size.height;
    final line = _horizon(height);
    final pixels = _scroll.offset;
    final delta = pixels - _pixels;
    _pixels = pixels;
    final measured = <String, _MeasuredBlock>{};
    String? current;
    double fraction = 0;
    for (final key in _flow.keys) {
      final box = _textKeys[key]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy - line;
      final bottom = top + box.size.height;
      measured[key] = (top: top, bottom: bottom);
      if (current == null && bottom > 0 && top < height - line) {
        current = key;
        fraction = (-top / box.size.height).clamp(0, 1);
      }
    }

    final edits = <String, _VersePass>{};
    if (_automatic && delta != 0 && _previous.isNotEmpty) {
      final now = WidgetsBinding.instance.currentFrameTimeStamp;
      for (final key in {..._previous.keys, ...measured.keys}) {
        final last = _previous[key];
        final latest = measured[key];
        final after =
            latest ?? (top: last!.top - delta, bottom: last.bottom - delta);
        final before =
            last ?? (top: after.top + delta, bottom: after.bottom + delta);
        if (delta < 0) {
          if (after.top >= 0) _entered.remove(key);
          continue;
        }
        if (before.top >= 0 && after.top <= 0) {
          _entered.putIfAbsent(key, () => now);
        }
        // A viewport-sized jump skips unseen blocks rather than reading them.
        if (delta >= height) _entered.remove(key);
        if (before.bottom > 0 && after.bottom <= 0) {
          final started = _entered.remove(key);
          if (started == null) continue;
          final words = _flow[key]!.block.text
              .trim()
              .split(RegExp(r'\s+'))
              .length;
          edits[key] = timedReadingPass(now - started, words)
              ? _VersePass.read
              : _VersePass.skim;
        }
      }
    }
    _previous = measured;
    if (current == null && _current != null) {
      current = _current;
      fraction = delta >= 0 ? 1 : 0;
    }
    if (_current != current || _fraction != fraction) {
      setState(() {
        _current = current;
        _fraction = fraction;
      });
    }
    if (edits.isNotEmpty) unawaited(_record(edits));
  }

  Future<void> _record(Map<String, _VersePass> edits) async {
    final scope = widget.scope;
    final tracked = {for (final key in edits.keys) key: ?_flow[key]};
    final touched = tracked.values.map((item) => item.group).toSet();
    await writeLocal(context, ref, (db) async {
      final completed = await db.transaction((txn) async {
        final before = <String, ReadingHistory>{};
        for (final group in touched) {
          for (final block in group.blocks) {
            final key = group.keyFor(block);
            final row = await journal.record('verse-pass/$scope/$key').get(txn);
            before[key] = (
              count: row?['count'] as int? ?? 0,
              lastRead: row?['lastRead'] as int?,
              skimmed: row?['skimmed'] == true,
            );
          }
        }
        final after = {...before};
        for (final key in tracked.keys) {
          final was = before[key]!;
          final edit = edits[key]!;
          final count = switch (edit) {
            _VersePass.read => was.count + 1,
            _VersePass.toggle => was.count > 0 ? 0 : 1,
            _VersePass.fill => math.max(1, was.count),
            _VersePass.skim => was.count,
          };
          final skimmed = count == 0 && edit == _VersePass.skim;
          if (was.count == count && was.skimmed == skimmed) continue;
          final now = DateTime.now().millisecondsSinceEpoch;
          final lastRead = count > 0 ? now : null;
          after[key] = (count: count, lastRead: lastRead, skimmed: skimmed);
          await putEntry(txn, 'verse-pass', '$scope/$key', {
            'scope': scope,
            'block': key,
            'count': count,
            'lastRead': lastRead,
            'skimmed': skimmed,
          });
        }
        return touched
            .where((group) => !group.complete(before) && group.complete(after))
            .lastOrNull;
      });
      if (!mounted || completed == null || widget.scope != scope) return;
      final visible = widget.groups
          .where((g) => g.ref == completed.ref)
          .firstOrNull;
      if (visible == null ||
          !listEquals(
            visible.blocks.map((b) => b.id).toList(),
            completed.blocks.map((b) => b.id).toList(),
          )) {
        return;
      }
      _celebrationTimer?.cancel();
      setState(() => _notice = widget.celebration(visible));
      _celebrationTimer = Timer(const Duration(milliseconds: 2200), () {
        setState(() => _notice = null);
      });
    });
  }

  void _markToHere() {
    if (_current == null) return;
    final edits = <String, _VersePass>{};
    for (final key in _flow.keys) {
      edits[key] = _VersePass.fill;
      if (key == _current) break;
    }
    unawaited(_record(edits));
  }

  @override
  Widget build(BuildContext c) {
    final t = c.t.tracker;
    final here = _flow[_current] ?? _flow.values.firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 5,
            children: [
              Text(
                widget.subtitle,
                style: const TextStyle(color: _trackerMuted, fontSize: 13),
              ),
              ?widget.beforeSummary,
              Semantics(
                identifier: 'verse-study-summary',
                liveRegion: true,
                child: Text(
                  widget.summary,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              widget.header,
            ],
          ),
        ),
        const Divider(height: 1, color: _trackerBorder),
        Expanded(
          child: LayoutBuilder(
            builder: (_, size) {
              final horizon = _horizon(size.maxHeight);
              return Stack(
                key: _viewport,
                children: [
                  ListView.builder(
                    key: const ValueKey('verse-study-scroll'),
                    controller: _scroll,
                    padding: EdgeInsets.fromLTRB(
                      12,
                      horizon + 4,
                      12,
                      size.maxHeight - horizon + 16,
                    ),
                    itemCount: widget.groups.length,
                    itemBuilder: (_, i) => _group(c, widget.groups[i]),
                  ),
                  if (_automatic)
                    PositionedDirectional(
                      top: horizon,
                      start: 0,
                      end: 0,
                      child: IgnorePointer(
                        child: Container(
                          height: 1,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: AlignmentDirectional.centerStart,
                              end: AlignmentDirectional.centerEnd,
                              colors: [
                                _trackerGold.withValues(alpha: .5),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_notice case final notice?)
                    PositionedDirectional(
                      start: 12,
                      end: 12,
                      bottom: 10,
                      child: IgnorePointer(
                        child: Center(
                          child: Semantics(
                            liveRegion: true,
                            identifier: 'verse-study-celebration',
                            child: Chip(
                              avatar: const Icon(
                                Icons.check_circle,
                                color: _trackerGold,
                              ),
                              label: Text(notice),
                              side: const BorderSide(color: _trackerGold),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        if (here != null)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _trackerSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _trackerBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.at(
                    name: here.block.label,
                    verse: _verseLabel(c, here.group.address),
                  ),
                  style: const TextStyle(
                    color: _trackerGold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Wrap(
                  spacing: 7,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      onPressed: _current == null ? null : _markToHere,
                      child: Text(c.t.markThrough),
                    ),
                    FilterChip(
                      label: Text(_automatic ? c.t.automatic : t.manual),
                      selected: _automatic,
                      onSelected: (value) => setState(() {
                        _automatic = value;
                        _entered.clear();
                      }),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _group(BuildContext c, _VerseGroup group) {
    final t = c.t.tracker;
    final visible = group.blocks.where((b) => !b.folded).toList();
    final done = visible
        .where(
          (b) =>
              b.trackable && (widget.history[group.keyFor(b)]?.count ?? 0) > 0,
        )
        .length;
    final progress = group.complete(widget.history)
        ? widget.completionLabel ?? t.complete
        : t.unitsRead(done: done, total: visible.length);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _verseLabel(c, group.address),
                style: const TextStyle(
                  color: _trackerGold,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Semantics(
                identifier:
                    'verse-${group.address.chapter}-${group.address.verse}-progress',
                label: progress,
                excludeSemantics: true,
                child: Wrap(
                  spacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final block in visible)
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              block.trackable &&
                                  (widget.history[group.keyFor(block)]?.count ??
                                          0) >
                                      0
                              ? block.color
                              : _trackerBorder,
                        ),
                      ),
                    Text(
                      progress,
                      textDirection: progress.startsWith('✓')
                          ? TextDirection.ltr
                          : null,
                      style: const TextStyle(
                        color: _trackerMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.attach case final attach?)
                Semantics(
                  identifier: 'inline-add-${group.address.verse}',
                  child: TextButton(
                    onPressed: () => attach(group),
                    child: Text(t.addOne),
                  ),
                ),
            ],
          ),
          for (final block in group.blocks) _block(c, group, block),
        ],
      ),
    );
  }

  Widget _block(BuildContext c, _VerseGroup group, _VerseBlock block) {
    final t = c.t.tracker;
    final key = group.keyFor(block);
    final fold = widget.fold;
    final semKey =
        '${group.address.chapter}-${group.address.verse}-${block.id}';
    if (block.folded && fold != null) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 34),
          child: Semantics(
            identifier: 'unfold-$semKey',
            child: TextButton(
              onPressed: () => fold(group, block),
              child: Text('${block.label} · ${t.folded} · ${t.open}'),
            ),
          ),
        ),
      );
    }
    final state = widget.history[key];
    final count = state?.count ?? 0;
    final skimmed = state?.skimmed == true;
    final name = block.meta == null
        ? block.label
        : '${block.label} · ${block.meta}';
    final active = _automatic && key == _current;
    final fill = count > 0
        ? 1.0
        : active
        ? _fraction
        : 0.0;
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: block.commentary ? 12 : 0,
        bottom: 6,
      ),
      child: Stack(
        children: [
          Container(
            margin: const EdgeInsetsDirectional.only(start: 30),
            padding: EdgeInsets.all(block.commentary ? 10 : 8),
            decoration: BoxDecoration(
              color: block.commentary
                  ? _trackerBlue.withValues(alpha: .08)
                  : _trackerSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: (block.commentary ? _trackerBlue : _trackerGold)
                    .withValues(alpha: active ? .40 : .16),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (block.meta != null || block.commentary)
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        block.label,
                        style: TextStyle(
                          color: block.color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (block.meta case final meta?)
                        Text(
                          meta,
                          style: const TextStyle(
                            color: _trackerMuted,
                            fontSize: 12,
                          ),
                        ),
                      if (block.commentary && block.trackable && fold != null)
                        Semantics(
                          identifier: 'fold-$semKey',
                          child: TextButton(
                            onPressed: () => fold(group, block),
                            child: Text(t.fold),
                          ),
                        ),
                    ],
                  ),
                Text(
                  key: block.inFlow
                      ? _textKeys.putIfAbsent(key, GlobalKey.new)
                      : null,
                  block.text,
                  textDirection: block.trackable ? TextDirection.rtl : null,
                  textAlign: block.trackable ? TextAlign.right : null,
                  style: block.trackable
                      ? sourceStyle(block.text).copyWith(
                          fontSize: block.commentary ? 19 : 23,
                          height: 1.65,
                        )
                      : const TextStyle(color: _trackerMuted),
                ),
                if (skimmed)
                  Text(
                    c.t.skimmed,
                    style: const TextStyle(color: _trackerMuted, fontSize: 11),
                  ),
              ],
            ),
          ),
          if (block.trackable)
            PositionedDirectional(
              start: 0,
              top: 4,
              bottom: 4,
              width: 28,
              child: Semantics(
                identifier: 'mark-$semKey',
                button: true,
                toggled: count > 0,
                label: count > 0 ? t.unmark(name: name) : t.mark(name: name),
                value: count > 0
                    ? c.t.readTimes(count: '$count')
                    : skimmed
                    ? c.t.skimmed
                    : null,
                onTap: () => _record({key: _VersePass.toggle}),
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => _record({key: _VersePass.toggle}),
                  borderRadius: BorderRadius.circular(14),
                  child: LayoutBuilder(
                    builder: (_, bounds) => Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        Container(
                          width: 3,
                          decoration: BoxDecoration(
                            color: skimmed
                                ? block.color.withValues(alpha: .42)
                                : _trackerBorder,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        Container(
                          width: 3,
                          height: bounds.maxHeight * fill,
                          decoration: BoxDecoration(
                            color: block.color,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        if (count > 0)
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: _ReadingDot(
                              gold: block.color,
                              count: count == 1 ? 0 : count,
                              motion: null,
                            ),
                          ),
                        if (active)
                          Positioned(
                            top: math.max(0, bounds.maxHeight - 8) * _fraction,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: block.color,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(color: block.color, blurRadius: 8),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
