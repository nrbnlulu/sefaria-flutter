part of 'main.dart';

enum Language { hebrew, both, english }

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
    final p = result.value;
    final saved =
        ref.watch(savedRefs).value?.any((r) => r.reference == p?.reference) ??
        false;
    return Scaffold(
      appBar: AppBar(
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
          (data) => _Reading(
            key: ValueKey(target.value),
            p: data,
            initial: target.value == reference ? index : null,
            lang: lang.value,
            font: font.value,
            find: find.value,
            close: () => find.value = false,
            go: (s) {
              target.value = s;
              find.value = false;
            },
          ),
          () => ref.invalidate(provider),
        ),
      ),
    );
  }
}

typedef _Match = ({int index, bool english, int start, int end});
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
  });
  final Passage p;
  final int? initial;
  final Language lang;
  final double font;
  final bool find;
  final VoidCallback close;
  final ValueChanged<String> go;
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
    final already = useRef(false);
    final input = useTextEditingController();
    final q = useQuery(input);
    final scope = useState(0);
    final include = useState(false);
    final cursor = useState(0);
    final page = useState(0);
    final alongside = useState<Commentary?>(null);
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
      if (controller.isAttached) controller.jumpTo(index: i);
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
      if (db == null || !journalState.hasValue || n == 0) return null;
      Timer? timer;
      final storage = db;
      void persist() {
        recordVisit(storage, p, current.value).catchError((Object error) {
          if (c.mounted) {
            ScaffoldMessenger.of(c)
                .showSnackBar(SnackBar(content: Text(t.saveError)));
          }
        });
      }

      void update() {
        final visible =
            positions.itemPositions.value
                .where((v) => v.itemTrailingEdge > 0 && v.itemLeadingEdge < 1)
                .toList()
              ..sort((a, b) => a.index.compareTo(b.index));
        if (visible.isEmpty) return;
        final i = visible.first.index.clamp(0, n - 1);
        if (current.value != i) {
          current.value = i;
          timer?.cancel();
          timer = Timer(const Duration(milliseconds: 400), persist);
        }
        if (auto &&
            !already.value &&
            visible.any((v) => v.index == n && v.itemLeadingEdge < 1)) {
          already.value = true;
          writeLocal(c, ref, (db) => finishSection(db, p));
        }
      }

      persist();
      positions.itemPositions.addListener(update);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (c.mounted) update();
      });
      return () {
        positions.itemPositions.removeListener(update);
        if (timer?.isActive == true) {
          timer!.cancel();
          persist();
        }
      };
    }, [db, auto, p, journalState.hasValue]);
    void move(int delta) {
      if (matches.isEmpty) return;
      cursor.value = (cursor.value + delta) % matches.length;
      scroll(matches[cursor.value].index);
    }

    Future<void> commentary(int i) async {
      final result = await sheet<Commentary>(
        c,
        _Connections(p: p, index: i, lang: lang),
      );
      if (result != null && c.mounted) {
        current.value = i;
        alongside.value = result;
      }
    }

    final selected = matches.isEmpty
        ? null
        : matches[cursor.value.clamp(0, matches.length - 1)];
    final readCount = byKind(
      records,
      'read',
    ).where((r) => r['book'] == p.bookKey).length;
    final chapter = p.reference.startsWith('${p.bookKey} ')
        ? int.tryParse(p.reference.substring(p.bookKey.length + 1))
        : null;
    final bookFraction = p.chapterCount > 0
        ? ((chapter ?? readCount) / p.chapterCount).clamp(0, 1).toDouble()
        : 0.0;
    Widget article() => ScrollablePositionedList.builder(
      itemScrollController: controller,
      itemPositionsListener: positions,
      initialScrollIndex: current.value,
      padding: inset,
      itemCount: n + 1,
      itemBuilder: (_, i) {
        if (i == n) {
          return Column(
            children: [
              if (n == 0 ||
                  lang == Language.hebrew && p.hebrew.every((s) => s.isEmpty) ||
                  lang == Language.english && p.english.every((s) => s.isEmpty))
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
            for (final r in highlights) ...[r['start'] as int, r['end'] as int],
            for (final m in found) ...[m.start, m.end],
          }.toList()..sort();
          for (var b = 0; b < boundaries.length - 1; b++) {
            final start = boundaries[b], end = boundaries[b + 1];
            final mark = highlights
                .where(
                  (r) =>
                      (r['start'] as int) <= start && (r['end'] as int) >= end,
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
                      : _noteTints[_noteColor(mark)],
                  color: mark != null || match != null ? ink : null,
                ),
              ),
            );
          }
          return SelectableText.rich(
            TextSpan(children: spans),
            key: ValueKey('verse-$i-$en-${selectionEpoch.value}'),
            textDirection: en ? TextDirection.ltr : TextDirection.rtl,
            style: TextStyle(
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
                    selection: TextSelection.collapsed(offset: range.end),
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
                  colorScheme: Theme.of(ctx).colorScheme
                      .copyWith(surface: navy, onSurface: Colors.white),
                ),
                child: AdaptiveTextSelectionToolbar.buttonItems(
                  anchors: editable.contextMenuAnchors,
                  buttonItems: [
                    ContextMenuButtonItem(
                      label: t.note,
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
                        final box = ctx.findRenderObject() as RenderBox?;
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
          );
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      number(c, i + 1),
                      style: const TextStyle(
                        color: amber,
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
                          (i >= p.hebrew.length || p.hebrew[i].isEmpty);
                      final text = en
                          ? (i < p.english.length ? p.english[i] : '')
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
                            (r) => r['ref'] == p.reference && r['index'] == i,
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
                    icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: t.commentaries,
                    onPressed: () => commentary(i),
                    icon: const Icon(Icons.forum_outlined, size: 18),
                  ),
                ],
              ),
              if ((lang != Language.english || find) && i < p.hebrew.length)
                passageText(p.hebrew[i], false),
              if ((lang != Language.hebrew || find && include.value) &&
                  i < p.english.length)
                passageText(p.english[i], true),
            ],
          ),
        );
      },
    );
    return Column(
      children: [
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
              : alongside.value == null
              ? article()
              : LayoutBuilder(
                  builder: (_, bounds) {
                    final item = alongside.value!;
                    final side = Column(
                      children: [
                        ListTile(
                          title: Text(he(c) ? item.heTitle : item.title),
                          trailing: IconButton(
                            onPressed: () => alongside.value = null,
                            icon: const Icon(Icons.close),
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: inset,
                            child: SelectableText(
                              _commentText(item, lang),
                              style: sourceStyle(_commentText(item, lang)),
                            ),
                          ),
                        ),
                      ],
                    );
                    return Flex(
                      direction: bounds.maxWidth > 600
                          ? Axis.horizontal
                          : Axis.vertical,
                      children: [
                        Expanded(child: article()),
                        Expanded(child: side),
                      ],
                    );
                  },
                ),
        ),
        if (selection.value case final selectedText?)
          Column(
            children: [
              Container(
                color: navy,
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.edit_note),
                      label: Text(t.note),
                      onPressed: () {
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
                      },
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.border_color_outlined),
                      label: Text(t.highlight),
                      onPressed: () {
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
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        selectedText.clear();
                        commentary(selectedText.index);
                      },
                      child: Text(t.commentaries),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: selectedText.text),
                        );
                        selectedText.clear();
                      },
                      child: Text(t.copyText),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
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
                            ScaffoldMessenger.of(c).showSnackBar(
                              SnackBar(content: Text(t.saveError)),
                            );
                          }
                        }
                      },
                      child: Text(t.shareText),
                    ),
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
        Material(
          color: ivory,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: inset,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${he(c) ? p.heReference : p.reference}${chapter != null && p.chapterCount > 0 ? ' / ${number(c, p.chapterCount)}' : ''} · ${t.verse} ${number(c, current.value + 1)}',
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          ref.read(_destination.notifier).select(4);
                          Navigator.popUntil(c, (r) => r.isFirst);
                        },
                        child: Text(
                          p.chapterCount > 0
                              ? '${(100 * bookFraction).round()}%'
                              : t.progress,
                        ),
                      ),
                    ],
                  ),
                  LinearProgressIndicator(value: bookFraction),
                ],
              ),
            ),
          ),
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
  });
  final Passage p;
  final int index;
  final Language lang;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final tab = useState(0);
    final author = useState<String?>(null);
    final all = useState(false);
    final t = c.t;
    final source = p.segmentRef(index);
    final comments = commentaries(source);
    final rel = related(source);
    return Column(
      children: [
        sheetHeading(
          c,
          '${t.commentaries} · ${he(c) ? '${p.heReference}:${number(c, index + 1)}' : source}',
        ),
        textTabs(
          [t.commentaries, t.translations, t.linked, t.topics],
          tab.value,
          (v) => tab.value = v,
        ),
        Expanded(
          child: tab.value == 0
              ? asyncBody(ref.watch(comments), (items) {
                  if (items.isEmpty) return empty(t.noComments);
                  final authors = items.map((v) => v.author).toSet().toList();
                  final active = author.value ?? authors.first;
                  final chosen = items
                      .where((v) => v.author == active)
                      .toList();
                  return ListView.builder(
                    padding: inset,
                    itemCount: chosen.length + 1,
                    itemBuilder: (_, i) {
                      if (i == 0) {
                        return Wrap(
                          spacing: 6,
                          children: [
                            for (final name in authors.take(
                              all.value ? authors.length : 4,
                            ))
                              ChoiceChip(
                                label: Text(
                                  he(c)
                                      ? items
                                            .firstWhere((v) => v.author == name)
                                            .heAuthor
                                      : name,
                                ),
                                selected: active == name,
                                onSelected: (_) => author.value = name,
                              ),
                            if (authors.length > 4)
                              ActionChip(
                                label: Text(all.value ? t.close : t.more),
                                onPressed: () => all.value = !all.value,
                              ),
                          ],
                        );
                      }
                      final item = chosen[i - 1];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${he(c) ? item.heTitle : item.title}  ${item.period}',
                            style: const TextStyle(color: amber),
                          ),
                          SelectableText(
                            _commentText(item, lang),
                            style: sourceStyle(_commentText(item, lang))
                                .copyWith(height: 1.6, fontSize: 19),
                          ),
                          Wrap(
                            spacing: 6,
                            children: [
                              FilledButton(
                                onPressed: () => Navigator.pop(c, item),
                                child: Text(t.alongside),
                              ),
                              OutlinedButton(
                                onPressed: () =>
                                    editMark(c, ref, p, index, comment: item),
                                child: Text(t.save),
                              ),
                            ],
                          ),
                          const Divider(),
                        ],
                      );
                    },
                  );
                }, () => ref.invalidate(comments))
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
                  final english =
                      tab.value == 1 &&
                      index < p.english.length &&
                      p.english[index].isNotEmpty;
                  return ListView.builder(
                    padding: inset,
                    itemCount:
                        links.length + (english || links.isEmpty ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i == 0 && english) {
                        return panel(
                          SelectableText(
                            p.english[index],
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontFamily: 'Source Serif',
                              fontSize: 18,
                            ),
                          ),
                        );
                      }
                      if (links.isEmpty) return empty(t.noResults);
                      final l = links[i - (english ? 1 : 0)];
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
