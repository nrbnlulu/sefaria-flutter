import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:html/parser.dart' as html;
import 'package:http/http.dart' as http;
import 'package:sembast/sembast.dart';

import 'library.dart';

/// Separate records keep concurrent notes, reading positions and completions independent.
final journal = stringMapStoreFactory.store('study');
final entries = StreamProvider((ref) async* {
  final db = await ref.watch(database.future);
  yield* journal
      .query(finder: Finder(sortOrders: [SortOrder('time', false)]))
      .onSnapshots(db)
      .map((rows) => rows.map((r) => {...r.value, 'id': r.key}).toList());
});
Future<void> putEntry(
  DatabaseClient db,
  String kind,
  String key,
  Json fields,
) => journal.record('$kind/$key').put(db, {
  'kind': kind,
  'time': DateTime.now().millisecondsSinceEpoch,
  ...fields,
});

final pinnedCommentators = Provider<Set<String>>(
  (ref) => {
    for (final row in ref.watch(entries).value ?? <Json>[])
      if (row['kind'] == 'commentator' && row['author'] is String)
        row['author'] as String,
  },
);

Future<void> setCommentatorPinned(
  Database db,
  Commentary item,
  bool pinned,
) async {
  if (pinned) {
    await putEntry(db, 'commentator', item.author, {
      'author': item.author,
      'he': item.heAuthor,
    });
  } else {
    await journal.record('commentator/${item.author}').delete(db);
  }
}

Json position(Passage p, int index) => {
  'ref': p.reference,
  'he': p.heReference,
  'index': index,
  'book': p.bookKey,
  'heBook': p.heBook,
  'total': p.chapterCount,
};

Future<void> recordVisit(
  Database db,
  Passage p,
  int index, {
  int? wordOffset,
  bool english = false,
}) => db.transaction((txn) async {
  final now = DateTime.now();
  await journal.record('visit/${p.reference}').put(txn, {
    'kind': 'visit',
    'time': now.millisecondsSinceEpoch,
    ...position(p, index),
    if (wordOffset != null) ...{'wordOffset': wordOffset, 'english': english},
  });
  final day = journal.record('activity/${now.year}-${now.month}-${now.day}');
  if (!await day.exists(txn)) {
    await day.put(txn, {
      'kind': 'activity',
      'time': now.millisecondsSinceEpoch,
    });
  }
});

/// Explicit verse coverage takes precedence over legacy whole-section records.
Set<int> readSegments(Iterable<Json> rows, String reference, int count) {
  final progress = rows
      .where((r) => r['kind'] == 'coverage' && r['ref'] == reference)
      .firstOrNull;
  if (progress != null) {
    return (progress['segments'] as List? ?? [])
        .whereType<int>()
        .where((i) => i >= 0 && i < count)
        .toSet();
  }
  return rows.any((r) => r['kind'] == 'read' && r['ref'] == reference)
      ? Set.of(List.generate(count, (i) => i))
      : <int>{};
}

double sectionCoverage(Iterable<Json> rows, String reference) {
  final progress = rows
      .where((r) => r['kind'] == 'coverage' && r['ref'] == reference)
      .firstOrNull;
  if (progress != null) {
    final count = progress['count'] as int? ?? 0;
    final partial = progress['partial'] as Map? ?? {};
    return count == 0
        ? 0
        : (readSegments(rows, reference, count).length +
                  partial.values.whereType<num>().fold<double>(
                    0,
                    (sum, fraction) => sum + fraction.toDouble(),
                  )) /
              count;
  }
  return rows.any((r) => r['kind'] == 'read' && r['ref'] == reference) ? 1 : 0;
}

typedef ReadingHistory = ({int count, int? lastRead, bool skimmed});
typedef ReadingChange = ({Set<int> newlyRead, Map<int, int> passes});

bool timedReadingPass(Duration elapsed, int words) =>
    elapsed.inMilliseconds >= words * 70;

Map<int, ReadingHistory> readingHistory(Json? row) => {
  if (row?['sources'] case final Map sources)
    for (final entry in sources.entries)
      if (int.tryParse('${entry.key}') case final int index)
        if (entry.value case final Map value)
          index: (
            count: value['count'] as int? ?? 0,
            lastRead: value['lastRead'] as int?,
            skimmed: value['skimmed'] == true,
          ),
};

Future<void> resetReadingProgress(Database db, Passage p) =>
    db.transaction((txn) async {
      for (final kind in ['coverage', 'read', 'reading-passes']) {
        await journal.record('$kind/${p.reference}').delete(txn);
      }
    });

/// UTF-16 word boundaries, shared with the selectable text and resume anchors.
/// Ranges are half-open and independent of wrapping, font size and pixels.
typedef WordRange = ({int start, int end});

int readingWordStart(String text, int offset) {
  offset = offset.clamp(0, text.length);
  while (offset > 0 &&
      offset < text.length &&
      text[offset].trim().isNotEmpty &&
      text[offset - 1].trim().isNotEmpty) {
    offset--;
  }
  while (offset < text.length && text[offset].trim().isEmpty) {
    offset++;
  }
  return offset;
}

String _wordKey(int index, bool english) => '$index/${english ? 'en' : 'he'}';

List<WordRange> _decodeRanges(dynamic value) => [
  if (value is List)
    for (final pair in value)
      if (pair is List &&
          pair.length == 2 &&
          pair[0] is int &&
          pair[1] is int &&
          pair[1] > pair[0])
        (start: pair[0] as int, end: pair[1] as int),
];

List<WordRange> readWordRanges(
  Iterable<Json> rows,
  Passage p,
  int index,
  bool english,
) {
  final text = _readingText(p, index, english);
  if (readSegments(
    rows,
    p.reference,
    p.hebrew.length > p.english.length ? p.hebrew.length : p.english.length,
  ).contains(index)) {
    return [(start: 0, end: text.length)];
  }
  final coverage = rows
      .where((r) => r['kind'] == 'coverage' && r['ref'] == p.reference)
      .firstOrNull;
  return [
    for (final r in _decodeRanges(
      (coverage?['words'] as Map?)?[_wordKey(index, english)],
    ))
      if (r.start < text.length)
        (
          start: r.start.clamp(0, text.length),
          end: r.end.clamp(0, text.length),
        ),
  ];
}

String _readingText(Passage p, int index, bool english) {
  final texts = english ? p.english : p.hebrew;
  return index >= 0 && index < texts.length ? texts[index] : '';
}

List<WordRange> _mergeRanges(List<WordRange> ranges) {
  ranges.sort((a, b) => a.start.compareTo(b.start));
  final merged = <WordRange>[];
  for (final r in ranges) {
    if (merged.isNotEmpty && r.start <= merged.last.end) {
      final last = merged.removeLast();
      merged.add((start: last.start, end: r.end > last.end ? r.end : last.end));
    } else {
      merged.add(r);
    }
  }
  return merged;
}

/// Read/unread a word interval, retaining gaps on either side. Null toggles.
Future<ReadingChange> setWordsRead(
  Database db,
  Passage p,
  int index,
  bool english,
  int start,
  int end,
  bool? value,
) => _editCoverage(db, p, (read, words) {
  _editWords(p, read, words, index, english, start, end, value);
});

void _editWords(
  Passage p,
  Set<int> read,
  Map<String, dynamic> words,
  int index,
  bool english,
  int start,
  int end,
  bool? value,
) {
  final text = _readingText(p, index, english);
  start = readingWordStart(text, start);
  end = readingWordStart(text, end);
  if (end <= start) return;
  final key = _wordKey(index, english);
  final wasComplete = read.contains(index);
  final ranges = wasComplete
      ? <WordRange>[(start: 0, end: text.length)]
      : _decodeRanges(words[key]);
  final covered = ranges.any((r) => r.start <= start && r.end >= end);
  final mark = value ?? !covered;
  // Editing a formerly complete passage must also remove its completion.
  read.remove(index);
  if (wasComplete) {
    words.remove(_wordKey(index, !english));
  }
  final next = mark
      ? _mergeRanges([...ranges, (start: start, end: end)])
      : <WordRange>[
          for (final r in ranges) ...[
            if (r.start < start)
              (start: r.start, end: r.end < start ? r.end : start),
            if (r.end > end) (start: r.start > end ? r.start : end, end: r.end),
          ],
        ];
  words[key] = [
    for (final r in next) [r.start, r.end],
  ];
}

/// Mark only the interval actually traversed, never an unseen prefix after a
/// search, jump, manual skim, or reopening in the middle of a passage.
Future<ReadingChange> markReadingInterval(
  Database db,
  Passage p,
  Json from,
  Json to, {
  Map<int, bool> passes = const {},
  bool skipUnobserved = false,
}) => _editCoverage(
  db,
  p,
  (read, words) {
    final a = from['index'] as int;
    final b = to['index'] as int;
    final english = from['english'] == true;
    final toEnglish = to['english'] == true;
    for (final entry in passes.entries) {
      if (entry.value) read.add(entry.key);
    }
    if (a > b) return;
    if (a == b && (passes.containsKey(a) || read.contains(a))) return;
    if (a == b && english != toEnglish) {
      // Bilingual passages lay Hebrew before English. Passing between the two
      // blocks is forward reading; the reverse direction must never fill gaps.
      if (english) return;
      _editWords(
        p,
        read,
        words,
        a,
        false,
        from['wordOffset'] as int? ?? 0,
        _readingText(p, a, false).length,
        true,
      );
      _editWords(
        p,
        read,
        words,
        b,
        true,
        0,
        to['wordOffset'] as int? ?? 0,
        true,
      );
      return;
    }
    for (var i = a; i <= b; i++) {
      if (read.contains(i) || passes[i] == false) continue;
      if (skipUnobserved && i != a && i != b) continue;
      final en = i == b ? toEnglish : english;
      _editWords(
        p,
        read,
        words,
        i,
        en,
        i == a ? from['wordOffset'] as int? ?? 0 : 0,
        i == b ? to['wordOffset'] as int? ?? 0 : _readingText(p, i, en).length,
        true,
      );
    }
  },
  passes: passes,
  scrolling: true,
);

Future<ReadingChange> markReadThrough(Database db, Passage p, Json to) =>
    _editCoverage(db, p, (read, words) {
      final index = to['index'] as int;
      for (var i = 0; i < index; i++) {
        read.add(i);
        words.remove(_wordKey(i, false));
        words.remove(_wordKey(i, true));
      }
      _editWords(
        p,
        read,
        words,
        index,
        to['english'] == true,
        0,
        to['wordOffset'] as int? ?? 0,
        true,
      );
    });

/// Record whole passages crossed at the compact reader's reading line.
Future<ReadingChange> recordReadingPasses(
  Database db,
  Passage p,
  Map<int, bool> passes,
) => _editCoverage(
  db,
  p,
  (read, _) => read.addAll([
    for (final entry in passes.entries)
      if (entry.value) entry.key,
  ]),
  passes: passes,
  scrolling: true,
);

/// Merge inside a transaction so scrolling and manual edits cannot lose updates.
/// A null value toggles the requested segments using the latest stored state.
Future<ReadingChange> setSegmentsRead(
  Database db,
  Passage p,
  Iterable<int> indices,
  bool? value,
) => _editCoverage(db, p, (read, words) {
  final count = p.hebrew.length > p.english.length
      ? p.hebrew.length
      : p.english.length;
  for (final i in indices.where((i) => i >= 0 && i < count)) {
    if (value ?? !read.contains(i)) {
      read.add(i);
    } else {
      read.remove(i);
    }
    words.remove(_wordKey(i, false));
    words.remove(_wordKey(i, true));
  }
});

Future<ReadingChange> _editCoverage(
  Database db,
  Passage p,
  void Function(Set<int>, Map<String, dynamic>) edit, {
  Map<int, bool> passes = const {},
  bool scrolling = false,
}) => db.transaction((txn) async {
  final count = p.hebrew.length > p.english.length
      ? p.hebrew.length
      : p.english.length;
  final newPassCounts = <int, int>{};
  if (count == 0) return (newlyRead: <int>{}, passes: newPassCounts);
  final coverage = journal.record('coverage/${p.reference}');
  final completion = journal.record('read/${p.reference}');
  final previous = await coverage.get(txn);
  final completed = await completion.get(txn);
  final previousRead = readSegments(
    [?previous, ?completed],
    p.reference,
    count,
  );
  final read = {...previousRead};
  final words = Map<String, dynamic>.from(previous?['words'] as Map? ?? {});
  edit(read, words);
  final partial = <String, double>{};
  for (var i = 0; i < count; i++) {
    var fraction = 0.0;
    for (final english in [false, true]) {
      final tokens = RegExp(r'\S+').allMatches(_readingText(p, i, english));
      final ranges = _decodeRanges(words[_wordKey(i, english)]);
      if (tokens.isEmpty || ranges.isEmpty) continue;
      final covered =
          tokens
              .where(
                (word) => ranges.any(
                  (r) => r.start <= word.start && r.end >= word.end,
                ),
              )
              .length /
          tokens.length;
      if (covered > fraction) fraction = covered;
    }
    if (fraction == 1) read.add(i);
    if (read.contains(i)) {
      words.remove(_wordKey(i, false));
      words.remove(_wordKey(i, true));
    } else if (fraction > 0) {
      partial['$i'] = fraction;
    }
  }
  await coverage.put(txn, {
    'kind': 'coverage',
    'time': DateTime.now().millisecondsSinceEpoch,
    ...position(p, 0),
    'count': count,
    'segments': read.toList()..sort(),
    'words': words,
    'partial': partial,
  });
  if (read.length == count) {
    if (completed == null) {
      await completion.put(txn, {
        'kind': 'read',
        'time': DateTime.now().millisecondsSinceEpoch,
        ...position(p, 0),
      });
    }
  } else {
    await completion.delete(txn);
  }

  final newlyRead = read.difference(previousRead);
  if (passes.isNotEmpty || newlyRead.isNotEmpty) {
    final record = journal.record('reading-passes/${p.reference}');
    final previousHistory = readingHistory(await record.get(txn));
    final history = {...previousHistory};
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final index in newlyRead) {
      if (scrolling) {
        // Word coverage can reach 100% before a full reading pass is detected.
        history.putIfAbsent(
          index,
          () => (count: 0, lastRead: null, skimmed: false),
        );
      } else if (history[index]?.count == 0) {
        history.remove(index);
      }
    }
    for (final entry in passes.entries) {
      final index = entry.key;
      // Fully marked sources without separate history already have one reading.
      final previousCount =
          previousHistory[index]?.count ??
          (previousRead.contains(index) ? 1 : 0);
      if (entry.value) {
        final count = previousCount + 1;
        newPassCounts[index] = count;
        history[index] = (count: count, lastRead: now, skimmed: false);
      } else if (previousCount == 0) {
        history[index] = (count: 0, lastRead: null, skimmed: true);
      }
    }
    if (!mapEquals(previousHistory, history)) {
      if (history.isEmpty) {
        await record.delete(txn);
      } else {
        await record.put(txn, {
          'kind': 'reading-passes',
          'time': now,
          ...position(p, 0),
          'sources': {
            for (final entry in history.entries)
              '${entry.key}': {
                'count': entry.value.count,
                'lastRead': ?entry.value.lastRead,
                'skimmed': entry.value.skimmed,
              },
          },
        });
      }
    }
  }
  return (newlyRead: newlyRead, passes: newPassCounts);
});

Future<ReadingChange> finishSection(Database db, Passage p) => setSegmentsRead(
  db,
  p,
  List.generate(
    p.hebrew.length > p.english.length ? p.hebrew.length : p.english.length,
    (i) => i,
  ),
  true,
);

Future<void> saveMark(
  Database db,
  Passage p,
  int i, {
  required String group,
  required String note,
  required String excerpt,
  String? commentary,
  String? heCommentary,
}) async {
  await db.transaction((txn) async {
    await stringMapStoreFactory
        .store('downloads')
        .record(p.reference)
        .put(txn, p.toMap());
    final key = commentary ?? p.segmentRef(i);
    await journal.record('mark/$key').put(txn, {
      'kind': 'mark',
      'time': DateTime.now().millisecondsSinceEpoch,
      ...position(p, i),
      'group': group,
      'note': note,
      'excerpt': excerpt,
      'source': key,
      'label': heCommentary ?? '${p.heReference}:${i + 1}',
    });
    if (group.isNotEmpty) {
      await journal.record('group/$group').put(txn, {
        'kind': 'group',
        'name': group,
        'time': DateTime.now().millisecondsSinceEpoch,
      });
    }
  });
}

String clean(dynamic value) {
  if (value is List) return value.map(clean).join('\n');
  return value is String ? html.parseFragment(value).text?.trim() ?? '' : '';
}

/// An annotation is independent of a bookmark; several selections may be saved
/// in the same verse, including overlapping selections and both languages.
Future<void> saveAnnotation(
  Database db,
  Passage p,
  int index, {
  String? id,
  required String text,
  required String note,
  required int color,
  required String group,
  required int start,
  required int end,
  required bool english,
  Commentary? commentary,
}) => db.transaction((txn) async {
  final source = commentary == null
      ? (english ? p.english[index] : p.hebrew[index])
      : (english ? commentary.english : commentary.hebrew);
  if (start < 0 ||
      end <= start ||
      end > source.length ||
      source.substring(start, end) != text) {
    throw ArgumentError('The selected text no longer matches the source.');
  }
  await stringMapStoreFactory
      .store('downloads')
      .record(p.reference)
      .put(txn, p.toMap());
  final fields = <String, Object?>{
    'kind': 'annotation',
    'time': DateTime.now().millisecondsSinceEpoch,
    ...position(p, index),
    'source': commentary?.title ?? p.segmentRef(index),
    'label': commentary?.heTitle ?? '${p.heReference}:${index + 1}',
    if (commentary != null)
      'commentary': {
        'title': commentary.title,
        'heTitle': commentary.heTitle,
        'hebrew': commentary.hebrew,
        'english': commentary.english,
      },
    'excerpt': text,
    'note': note,
    'color': color.clamp(0, 3),
    'group': group,
    'start': start,
    'end': end,
    'english': english,
  };
  if (id == null) {
    // Sembast's generated keys avoid replacing another note on this verse.
    await journal.add(txn, fields);
  } else {
    await journal.record(id).put(txn, fields);
  }
  if (group.isNotEmpty) {
    await journal.record('group/$group').put(txn, {
      'kind': 'group',
      'name': group,
      'time': DateTime.now().millisecondsSinceEpoch,
    });
  }
});

Commentary? annotationCommentary(Json row) {
  final saved = row['commentary'];
  if (saved is! Map) return null;
  return (
    title: saved['title'] as String,
    heTitle: saved['heTitle'] as String,
    hebrew: saved['hebrew'] as String,
    english: saved['english'] as String,
    author: '',
    heAuthor: '',
    period: '',
    periodStart: null,
  );
}

String bilingual(dynamic value, bool he) {
  if (value is! Map) return clean(value);
  final preferred = clean(value[he ? 'he' : 'en']);
  return preferred.isNotEmpty ? preferred : clean(value[he ? 'en' : 'he']);
}

dynamic _decode(Uint8List bytes) => jsonDecode(utf8.decode(bytes));
final publicApi = Provider((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return SefariaApi(client);
});

class SefariaApi {
  SefariaApi(this.client);
  final http.Client client;
  Future<dynamic> request(
    List<String> path, {
    Map<String, String>? query,
    Json? body,
  }) async {
    final uri = Uri(
      scheme: 'https',
      host: 'www.sefaria.org',
      pathSegments: ['api', ...path],
      queryParameters: query,
    );
    final response =
        await (body == null
                ? client.get(uri)
                : client.post(uri, body: {'json': jsonEncode(body)}))
            .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw FormatException('HTTP ${response.statusCode}');
    }
    final data = await compute(_decode, response.bodyBytes);
    if (data is Map && data.containsKey('error')) {
      throw FormatException('${data['error']}');
    }
    return data;
  }
}

final calendar = FutureProvider.autoDispose((ref) async {
  final now = DateTime.now();
  final data = await ref
      .watch(publicApi)
      .request(
        ['calendars'],
        query: {
          'year': '${now.year}',
          'month': '${now.month}',
          'day': '${now.day}',
        },
      );
  return (data['calendar_items'] as List)
      .whereType<Map>()
      .where(
        (x) => ['Parashat Hashavua', 'Daf Yomi'].contains(x['title']['en']),
      )
      .toList();
});

String calendarReference(Map item) {
  final reference = (item['ref'] as String).split('-').first;
  // The calendar omits the side for Daf Yomi, while the reader works by side.
  return item['title']['en'] == 'Daf Yomi' &&
          RegExp(r' \d+$').hasMatch(reference)
      ? '${reference}a'
      : reference;
}

final topicDetails = FutureProvider.autoDispose.family<Map, String>(
  (ref, slug) async => await ref
      .watch(publicApi)
      .request(
        ['topics', slug],
        query: {'with_refs': '1', 'with_links': '1', 'annotate_links': '1'},
      ),
);
final topicDirectory = FutureProvider(
  (ref) async =>
      (await ref
                  .watch(publicApi)
                  .request(['topics'], query: {'limit': '1000', 'minify': '1'})
              as List)
          .whereType<Map>()
          .toList(),
);
final sheetDetails = FutureProvider.autoDispose.family<Map, String>(
  (ref, id) async => await ref.watch(publicApi).request(['sheets', id]),
);
final names = FutureProvider.autoDispose.family<Map, String>(
  (ref, q) async =>
      await ref.watch(publicApi).request(['name', q], query: {'limit': '40'}),
);
final lookupAuthors = FutureProvider.autoDispose.family<List<Map>, String>((
  ref,
  term,
) async {
  final api = ref.watch(publicApi);
  final data = await api.request(
    ['entity-search'],
    query: {'q': term, 'type': 'author', 'size': '20'},
  );
  final hits = (data['hits'] as List).whereType<Map>().toList();
  final query = term.toLowerCase();
  final hasNameMatch = hits.any(
    (hit) =>
        [
          hit['title_he'],
          hit['title_en'],
          ...(hit['titleVariants'] as List? ?? []),
        ].whereType<String>().any(
          (name) => name.toLowerCase().replaceAll('״', '"').contains(query),
        ),
  );
  if (hasNameMatch) return hits;
  try {
    final completion = await api.request(
      ['name', term],
      query: {'limit': '40'},
    );
    final bySlug = {for (final hit in hits) hit['slug']: hit};
    final hints = <Map>[];
    for (final hit
        in (completion['completion_objects'] as List? ?? []).whereType<Map>()) {
      if (hit['type'] != 'AuthorTopic') continue;
      final slug = hit['key'];
      hints.add(
        bySlug.remove(slug) ??
            {'slug': slug, 'title_${completion['lang']}': hit['title']},
      );
    }
    return [...hints, ...bySlug.values];
  } on Exception {
    if (hits.isEmpty) rethrow;
    return hits;
  }
});

final lookupBooks = FutureProvider.autoDispose.family<List<Map>, (String, int)>(
  (ref, query) async {
    final (term, page) = query;
    final data = await ref
        .watch(publicApi)
        .request(
          ['entity-search'],
          query: {
            'q': term,
            'type': 'book',
            'size': '30',
            'start': '${page * 30}',
          },
        );
    return (data['hits'] as List).whereType<Map>().toList();
  },
);

final authorProfile = FutureProvider.autoDispose.family<Map, String>(
  (ref, slug) async => await ref
      .watch(publicApi)
      .request(
        ['topics', slug],
        query: {'annotate_time_period': '1', 'with_indexes': '1'},
      ),
);
final related = FutureProvider.autoDispose.family<Map, String>(
  (ref, q) async => await ref
      .watch(publicApi)
      .request(['related', q], query: {'with_sheet_links': '0'}),
);
final previewText = FutureProvider.autoDispose.family<Map, String>(
  (ref, q) async => await ref
      .watch(publicApi)
      .request(['texts', q], query: {'context': '0', 'commentary': '0'}),
);
final bookShape = FutureProvider.autoDispose.family<List<Map>, String>((
  ref,
  q,
) async {
  final api = ref.watch(publicApi);
  final data = await Future.wait([
    api.request(['shape', q]),
    api.request(['v2', 'raw', 'index', q]),
  ]);
  final address = <String, String>{};
  void schema(Map node, String title) {
    if (node['addressTypes'] case final List types) {
      if (types.isNotEmpty) address[title] = types.first;
    }
    for (final child in (node['nodes'] as List? ?? []).whereType<Map>()) {
      final name = (child['titles'] as List? ?? [])
          .where((v) => v['primary'] == true && v['lang'] == 'en')
          .firstOrNull?['text'];
      schema(
        child,
        child['default'] == true || name == null ? title : '$title, $name',
      );
    }
  }

  schema(data[1]['schema'], data[1]['title']);
  Iterable<Map> leaves(List nodes) sync* {
    for (final node in nodes.whereType<Map>()) {
      final chapters = node['chapters'];
      if (chapters is List && chapters.isNotEmpty && chapters.first is Map) {
        yield* leaves(chapters);
      } else if (node['title'] is String) {
        yield {...node, 'talmud': address[node['title']] == 'Talmud'};
      }
    }
  }

  return leaves(data.first as List).toList();
});

typedef SearchQuery = ({
  String term,
  String type,
  String paths,
  bool exact,
  bool chronological,
  int page,
  String lang,
});
final searchHits = FutureProvider.autoDispose.family<List, SearchQuery>((
  ref,
  q,
) async {
  final api = ref.watch(publicApi);
  final paths = q.paths.split('|').where((s) => s.isNotEmpty).toList();
  final sheet = q.type == 'sheet';
  final data = await api.request(
    ['search-wrapper'],
    body: {
      'query': q.term,
      'type': sheet ? 'sheet' : 'text',
      'field': sheet
          ? 'content'
          : q.exact
          ? 'exact'
          : 'naive_lemmatizer',
      'source_proj': ['ref', 'heRef', 'categories', 'title', 'sheetId', 'lang'],
      'start': q.page * 30,
      'size': 30,
      'filters': [...paths, if (q.lang.isNotEmpty) q.lang],
      'filter_fields': [
        for (final _ in paths) 'path',
        if (q.lang.isNotEmpty) 'lang',
      ],
      'aggs': [],
      'sort_method': q.chronological ? 'sort' : 'score',
      'sort_fields': [if (q.chronological) sheet ? 'dateCreated' : 'comp_date'],
    },
  );
  return data['hits']['hits'] as List;
});

const tanakhBooks = {
  'Genesis': 50,
  'Exodus': 40,
  'Leviticus': 27,
  'Numbers': 36,
  'Deuteronomy': 34,
  'Joshua': 24,
  'Judges': 21,
  'I Samuel': 31,
  'II Samuel': 24,
  'I Kings': 22,
  'II Kings': 25,
  'Isaiah': 66,
  'Jeremiah': 52,
  'Ezekiel': 48,
  'Hosea': 14,
  'Joel': 4,
  'Amos': 9,
  'Obadiah': 1,
  'Jonah': 4,
  'Micah': 7,
  'Nahum': 3,
  'Habakkuk': 3,
  'Zephaniah': 3,
  'Haggai': 2,
  'Zechariah': 14,
  'Malachi': 3,
  'Psalms': 150,
  'Proverbs': 31,
  'Job': 42,
  'Song of Songs': 8,
  'Ruth': 4,
  'Lamentations': 5,
  'Ecclesiastes': 12,
  'Esther': 10,
  'Daniel': 12,
  'Ezra': 10,
  'Nehemiah': 13,
  'I Chronicles': 29,
  'II Chronicles': 36,
};
List<String> planDay(int day) {
  final all = [
    for (final book in tanakhBooks.entries)
      for (var i = 1; i <= book.value; i++) '${book.key} $i',
  ];
  final d = day.clamp(0, 364);
  return all.sublist(d * all.length ~/ 365, (d + 1) * all.length ~/ 365);
}
