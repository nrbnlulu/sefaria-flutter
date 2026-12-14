part of 'main.dart';

const _torahBooks = {
  'Genesis',
  'Exodus',
  'Leviticus',
  'Numbers',
  'Deuteronomy',
};

typedef _VerseAddress = ({int chapter, int verse});
typedef _TorahRange = ({String book, _VerseAddress first, _VerseAddress last});

final _torahRangePattern = RegExp(r'^(.+?) (\d+):(\d+)(?:-(?:(\d+):)?(\d+))?$');

_TorahRange _torahRange(String reference) {
  final m = _torahRangePattern.firstMatch(reference);
  if (m == null || !_torahBooks.contains(m[1])) {
    throw FormatException('Invalid Torah range: $reference');
  }
  final chapter = int.parse(m[2]!);
  final verse = int.parse(m[3]!);
  return (
    book: m[1]!,
    first: (chapter: chapter, verse: verse),
    last: (
      chapter: int.tryParse(m[4] ?? '') ?? chapter,
      verse: int.tryParse(m[5] ?? '') ?? verse,
    ),
  );
}

int _compareVerses(_VerseAddress a, _VerseAddress b) => a.chapter == b.chapter
    ? a.verse.compareTo(b.verse)
    : a.chapter.compareTo(b.chapter);

String _verseRef(String book, _VerseAddress v) =>
    '$book ${v.chapter}:${v.verse}';

bool _containsVerse(_TorahRange range, String book, _VerseAddress verse) =>
    range.book == book &&
    _compareVerses(verse, range.first) >= 0 &&
    _compareVerses(verse, range.last) <= 0;

String _verseLabel(BuildContext c, _VerseAddress v) =>
    '${number(c, v.chapter)}:${number(c, v.verse)}';

class _StudyShortcut extends StatelessWidget {
  const _StudyShortcut({
    required this.title,
    required this.icon,
    required this.open,
  });

  final String title;
  final IconData icon;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: _trackerSurface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Row(
            spacing: 8,
            children: [
              Icon(icon, size: 19, color: _trackerGold),
              Expanded(
                child: Text(title, style: const TextStyle(color: _trackerInk)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

enum _InlineAuthor {
  rashi('Rashi', 'רש״י'),
  ibnEzra('Ibn Ezra', 'אבן עזרא'),
  ramban('Ramban', 'רמב״ן'),
  sforno('Sforno', 'ספורנו'),
  orHaChaim('Or HaChaim', 'אור החיים');

  const _InlineAuthor(this.english, this.hebrew);
  final String english, hebrew;
  String label(BuildContext c) => he(c) ? hebrew : english;
}

// The v3 endpoint preserves the verse and comment nesting, including empty
// verses. Request the individual work instead of downloading all chapter links.
Future<Map> _hebrewStudyText(SefariaApi api, String reference) async {
  final data = await api.request(
    ['v3', 'texts', reference],
    query: {'version': 'hebrew'},
  );
  final result = data as Map;
  if ((result['versions'] as List?)?.isNotEmpty != true) {
    throw FormatException('No Hebrew version for $reference');
  }
  return result;
}

final _inlineCommentary = FutureProvider.autoDispose
    .family<List<List<_StudyComment>>, String>((ref, reference) async {
      final data = await _hebrewStudyText(ref.watch(publicApi), reference);
      return _studyText(data).map(_studyComments).toList();
    });

typedef _WeekTextQuery = ({String parasha, String? maftir, String prefix});
typedef _WeeklyVerseKey = ({String book, _VerseAddress address});

final _weekText = FutureProvider.autoDispose
    .family<Map<_WeeklyVerseKey, String>, _WeekTextQuery>((ref, query) async {
      final api = ref.watch(publicApi);
      final references = [query.parasha, ?query.maftir];
      final texts = await Future.wait([
        for (final reference in references)
          _hebrewStudyText(api, '${query.prefix}$reference'),
      ]);
      return {
        for (final (i, reference) in references.indexed)
          ..._keyedWeekText(texts[i], reference, query.prefix == 'Rashi on '),
      };
    });

Map<_WeeklyVerseKey, String> _keyedWeekText(
  Map data,
  String reference,
  bool commentary,
) {
  final range = _torahRange(reference);
  return {
    for (final entry in _rangedStudyText(data, range).entries)
      (book: range.book, address: entry.key): commentary
          ? _studyComments(entry.value)
                .map((comment) => comment.text)
                .join('\n')
          : _cleanStudyText(entry.value),
  };
}

List _studyText(Map data) =>
    ((data['versions'] as List?)?.firstOrNull as Map?)?['text'] as List? ??
    const [];

typedef _StudyComment = ({String opening, String text});

String _cleanStudyText(Object? value) {
  if (value is! String) return '';
  final fragment = html.parseFragment(value);
  for (final node in fragment.querySelectorAll(
    '.footnote, .footnote-marker, i[data-commentator]',
  )) {
    node.remove();
  }
  return fragment.text?.trim() ?? '';
}

List<_StudyComment> _studyComments(Object? value) => [
  for (final source in (value is List ? value : [value]).whereType<String>())
    if (_cleanStudyText(source) case final text when text.isNotEmpty)
      (
        opening:
            html
                .parseFragment(source)
                .querySelector('b, strong')
                ?.text
                .trim()
                .replaceFirst(RegExp(r'[.:׃]+$'), '') ??
            text.split(RegExp(r'\s+')).take(3).join(' '),
        text: text,
      ),
];

class _InlineStudy extends ConsumerWidget {
  const _InlineStudy(this.reference);
  final String reference;

  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final provider = passage(reference);
    return _TrackerPage(
      title: c.t.tracker.inline,
      child: asyncBody(
        ref.watch(provider),
        (p) => asyncBody(
          ref.watch(entries),
          (rows) => _InlineChapter(p: p, rows: rows),
          () => ref.invalidate(entries),
        ),
        () => ref.invalidate(provider),
      ),
    );
  }
}

class _InlineChapter extends ConsumerWidget {
  const _InlineChapter({required this.p, required this.rows});
  final Passage p;
  final List<Json> rows;

  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t.tracker;
    final options = {
      for (final row in byKind(rows, 'inline-author'))
        if (row['ref'] == p.reference) row['id']: row['enabled'] == true,
    };
    bool selected(_InlineAuthor author, [int? verse]) =>
        options['inline-author/${p.reference}/${verse ?? 'all'}/${author.name}'] ??
        (verse == null && author == _InlineAuthor.rashi);
    final authors = [
      for (final author in _InlineAuthor.values)
        if (selected(author) ||
            Iterable<int>.generate(
              p.hebrew.length,
              (i) => i + 1,
            ).any((v) => selected(author, v)))
          author,
    ];
    final texts = {
      for (final author in authors)
        author: ref.watch(
          _inlineCommentary('${author.english} on ${p.reference}'),
        ),
    };
    final folded = {
      for (final row in byKind(rows, 'inline-fold'))
        if (row['ref'] == p.reference && row['folded'] == true) row['block'],
    };
    final chapter = int.tryParse(p.reference.split(' ').last) ?? 1;
    final groups = [
      for (final (i, text) in p.hebrew.indexed)
        if (text.isNotEmpty)
          _VerseGroup(
            ref: p.segmentRef(i),
            address: (chapter: chapter, verse: i + 1),
            blocks: [
              _VerseBlock(
                id: 'text',
                label: t.verse(verse: number(c, i + 1)),
                text: text,
              ),
              for (final author in authors)
                if (selected(author) || selected(author, i + 1))
                  ..._inlineBlocks(
                    c,
                    author,
                    texts[author]!,
                    i,
                    folded,
                    p.segmentRef(i),
                  ),
            ],
          ),
    ];
    final history = _blockHistory(rows, 'inline');
    final readBlocks = groups.expand(
      (g) => g.blocks.where(
        (b) => !b.folded && (history[g.keyFor(b)]?.count ?? 0) > 0,
      ),
    );
    final verseCount = readBlocks.where((b) => !b.commentary).length;
    Future<void> setAuthor(_InlineAuthor author, int? verse, bool enabled) =>
        writeLocal(
          c,
          ref,
          (db) => putEntry(
            db,
            'inline-author',
            '${p.reference}/${verse ?? 'all'}/${author.name}',
            {'ref': p.reference, 'enabled': enabled},
          ),
        );

    Future<void> pick(int? verse) async {
      final author = await showModalBottomSheet<_InlineAuthor>(
        context: c,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final author in _InlineAuthor.values)
                ListTile(
                  title: Text(author.label(c)),
                  enabled: !selected(author),
                  trailing: selected(author, verse) && verse != null
                      ? const Icon(Icons.check)
                      : null,
                  onTap: selected(author)
                      ? null
                      : () => Navigator.pop(context, author),
                ),
            ],
          ),
        ),
      );
      if (c.mounted && author != null) {
        await setAuthor(author, verse, !selected(author, verse));
      }
    }

    return _VerseTracker(
      scope: 'inline',
      history: history,
      groups: groups,
      subtitle: he(c) ? p.heReference : p.reference,
      summary: t.inlineProgress(
        verses: verseCount,
        comments: readBlocks.length - verseCount,
      ),
      header: Wrap(
        spacing: 7,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(t.everyVerse),
          for (final author in authors.where((author) => selected(author)))
            InputChip(
              label: Text(author.label(c)),
              deleteButtonTooltipMessage: t.remove(name: author.label(c)),
              onDeleted: () => setAuthor(author, null, false),
            ),
          TextButton(onPressed: () => pick(null), child: Text(t.addAll)),
          if (texts.values.any((text) => text.hasError))
            TextButton(
              onPressed: () {
                for (final entry in texts.entries.where(
                  (e) => e.value.hasError,
                )) {
                  ref.invalidate(
                    _inlineCommentary('${entry.key.english} on ${p.reference}'),
                  );
                }
              },
              child: Text(c.t.retry),
            ),
        ],
      ),
      attach: (group) => pick(group.address.verse),
      fold: (group, block) => writeLocal(
        c,
        ref,
        (db) => putEntry(db, 'inline-fold', group.keyFor(block), {
          'ref': p.reference,
          'block': group.keyFor(block),
          'folded': !block.folded,
        }),
      ),
      celebration: (group) =>
          t.inlineDone(verse: number(c, group.address.verse)),
    );
  }
}

List<_VerseBlock> _inlineBlocks(
  BuildContext c,
  _InlineAuthor author,
  AsyncValue<List<List<_StudyComment>>> data,
  int index,
  Set<Object?> folded,
  String reference,
) {
  final label = author.label(c);
  final value = data.value;
  if (value == null) {
    return [
      _VerseBlock(
        id: '${author.name}-pending',
        label: label,
        text: data.hasError ? c.t.loadError : c.t.loading,
        commentary: true,
        trackable: false,
      ),
    ];
  }
  final comments = value.elementAtOrNull(index) ?? const <_StudyComment>[];
  return [
    for (final (i, comment) in comments.indexed)
      _VerseBlock(
        id: '${author.name}-$i',
        label: label,
        meta: c.t.tracker.opening(phrase: comment.opening),
        text: comment.text,
        commentary: true,
        folded: folded.contains('$reference/${author.name}-$i'),
      ),
  ];
}

typedef _TorahWeek = ({
  String reference,
  String name,
  String heName,
  List<_TorahRange> aliyot,
  String? specialMaftir,
  DateTime shabbat,
});

_TorahWeek _weekFromCalendar(List<Map> items, DateTime date) {
  final item = items.firstWhere(
    (item) => item['title']['en'] == 'Parashat Hashavua',
  );
  final aliyot = (item['extraDetails']?['aliyot'] as List? ?? [])
      .cast<String>();
  if (aliyot.length != 8) throw const FormatException('Missing aliyot');
  final reference = item['ref'] as String;
  final range = _torahRange(reference);
  final maftir = _torahRange(aliyot.last);
  final day = DateTime.utc(date.year, date.month, date.day);
  return (
    reference: reference,
    name: item['displayValue']['en'] as String,
    heName: item['displayValue']['he'] as String,
    aliyot: aliyot.map(_torahRange).toList(),
    // Special Maftir readings can come from another part of the Torah.
    specialMaftir:
        _containsVerse(range, maftir.book, maftir.first) &&
            _containsVerse(range, maftir.book, maftir.last)
        ? null
        : aliyot.last,
    shabbat: day.add(Duration(days: (DateTime.saturday - day.weekday) % 7)),
  );
}

Map<_VerseAddress, Object?> _rangedStudyText(Map data, _TorahRange range) {
  final text = _studyText(data);
  if (range.first.chapter == range.last.chapter) {
    return {
      for (final (i, value) in text.indexed)
        (chapter: range.first.chapter, verse: range.first.verse + i): value,
    };
  }
  return {
    for (final (chapter, verses) in text.indexed)
      if (verses is List)
        for (final (i, value) in verses.indexed)
          (
            chapter: range.first.chapter + chapter,
            verse: (chapter == 0 ? range.first.verse : 1) + i,
          ): value,
  };
}

class _WeeklyStudy extends ConsumerWidget {
  const _WeeklyStudy();

  @override
  Widget build(BuildContext c, WidgetRef ref) => _TrackerPage(
    title: c.t.tracker.weekTitle,
    child: asyncBody(
      ref
          .watch(calendar)
          .whenData((items) => _weekFromCalendar(items, DateTime.now())),
      (week) => asyncBody(
        ref.watch(entries),
        (rows) => _WeeklyReading(week: week, rows: rows),
        () => ref.invalidate(entries),
      ),
      () => ref.invalidate(calendar),
    ),
  );
}

class _WeeklyReading extends HookConsumerWidget {
  const _WeeklyReading({required this.week, required this.rows});
  final _TorahWeek week;
  final List<Json> rows;

  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t.tracker;
    final active = useState(0);
    final withRashi = rows.any(
      (row) => row['id'] == 'preference/shnayim' && row['rashi'] == true,
    );
    final days = week.shabbat
        .difference(
          DateTime.utc(
            DateTime.now().year,
            DateTime.now().month,
            DateTime.now().day,
          ),
        )
        .inDays;
    final portion = he(c) ? week.heName : week.name;
    final scope = 'shnayim/${week.shabbat.toIso8601String().split('T').first}';
    _WeekTextQuery query(String prefix) =>
        (parasha: week.reference, maftir: week.specialMaftir, prefix: prefix);
    final torahProvider = _weekText(query(''));
    final targumProvider = _weekText(query('Onkelos '));
    final rashiProvider = _weekText(query('Rashi on '));
    final torah = ref.watch(torahProvider);
    final targum = ref.watch(targumProvider);
    final rashi = withRashi ? ref.watch(rashiProvider) : null;
    final history = _blockHistory(rows, scope);
    return asyncBody(
      torah,
      (source) => asyncBody(targum, (translation) {
        final groups = [
          for (final entry in source.entries)
            _weeklyVerse(
              c,
              entry.key,
              entry.value,
              translation[entry.key] ?? '',
              rashi,
            ),
        ];
        final aliyot = [
          for (final aliyah in week.aliyot)
            groups
                .where(
                  (g) =>
                      g.ref == _verseRef(aliyah.book, g.address) &&
                      _containsVerse(aliyah, aliyah.book, g.address),
                )
                .toList()
              ..sort((a, b) => _compareVerses(a.address, b.address)),
        ];
        final completed = [
          for (final aliyah in aliyot)
            aliyah.where((g) => g.complete(history)).length,
        ];
        final selected = active.value;
        return _VerseTracker(
          key: ValueKey(selected),
          scope: scope,
          history: history,
          groups: aliyot[selected],
          subtitle: days <= 0
              ? t.shabbat(name: portion)
              : t.portion(name: portion, days: days),
          summary: t.aliyahProgress(
            aliyah: t.aliyot[selected],
            done: completed[selected],
            total: aliyot[selected].length,
          ),
          beforeSummary: Row(
            children: [
              for (final (i, name) in t.aliyot.indexed)
                Expanded(
                  child: Semantics(
                    identifier: 'aliyah-${i + 1}',
                    button: true,
                    selected: i == selected,
                    value: t.unitsRead(
                      done: completed[i],
                      total: aliyot[i].length,
                    ),
                    child: InkWell(
                      onTap: () => active.value = i,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 3,
                        ),
                        decoration: BoxDecoration(
                          color: i == selected
                              ? _trackerGold.withValues(alpha: .16)
                              : _trackerSurface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          spacing: 4,
                          children: [
                            FittedBox(child: Text(name, maxLines: 1)),
                            LinearProgressIndicator(
                              value: _readingFraction(
                                completed[i],
                                aliyot[i].length,
                              ),
                              minHeight: 3,
                              color: _trackerGold,
                              backgroundColor: _trackerBorder,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          header: Wrap(
            spacing: 7,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(t.one),
              SegmentedButton<bool>(
                selected: {withRashi},
                showSelectedIcon: false,
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? _readingBlue
                        : _trackerSurface,
                  ),
                  foregroundColor: const WidgetStatePropertyAll(_trackerInk),
                  side: const WidgetStatePropertyAll(
                    BorderSide(color: _trackerBorder),
                  ),
                ),
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Semantics(
                      identifier: 'shnayim-onkelos',
                      child: Text(t.onkelos),
                    ),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Semantics(
                      identifier: 'shnayim-onkelos-rashi',
                      child: Text(t.withRashi),
                    ),
                  ),
                ],
                onSelectionChanged: (selected) => writeLocal(
                  c,
                  ref,
                  (db) => putEntry(db, 'preference', 'shnayim', {
                    'rashi': selected.single,
                  }),
                ),
              ),
              if (rashi?.hasError == true)
                TextButton(
                  onPressed: () => ref.invalidate(rashiProvider),
                  child: Text(c.t.retry),
                ),
            ],
          ),
          completionLabel: withRashi
              ? '✓ 2+1+${_InlineAuthor.rashi.label(c)}'
              : '✓ 2+1',
          celebration: (group) =>
              t.weeklyDone(verse: number(c, group.address.verse)),
        );
      }, () => ref.invalidate(targumProvider)),
      () => ref.invalidate(torahProvider),
    );
  }
}

_VerseGroup _weeklyVerse(
  BuildContext c,
  _WeeklyVerseKey key,
  String text,
  String translation,
  AsyncValue<Map<_WeeklyVerseKey, String>>? rashi,
) {
  final t = c.t.tracker;
  final address = key.address;
  final verse = number(c, address.verse);
  final name = _InlineAuthor.rashi.label(c);
  final comments = rashi?.value?[key] ?? '';
  final first = _VerseBlock(
    id: 'first',
    label: t.scripture,
    meta: t.first,
    text: text.isEmpty ? c.t.missing : text,
    trackable: text.isNotEmpty,
  );
  return _VerseGroup(
    ref: _verseRef(key.book, address),
    address: address,
    blocks: [
      first,
      _VerseBlock(
        id: 'second',
        label: first.label,
        meta: t.second,
        text: first.text,
        trackable: first.trackable,
      ),
      _VerseBlock(
        id: 'onkelos',
        label: t.onkelosTitle,
        meta: t.attached,
        text: translation.isEmpty
            ? t.placeholder(name: t.onkelosTitle, verse: verse)
            : translation,
        commentary: true,
      ),
      if (rashi != null)
        _VerseBlock(
          id: 'rashi',
          label: name,
          meta: t.withTranslation,
          text: rashi.hasError
              ? c.t.loadError
              : !rashi.hasValue
              ? c.t.loading
              : comments.isEmpty
              ? t.placeholder(name: name, verse: verse)
              : comments,
          commentary: true,
          trackable: rashi.hasValue,
        ),
    ],
  );
}
