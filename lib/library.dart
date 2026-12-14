import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show FutureProviderFamily;
import 'package:html/parser.dart' as html;
import 'package:http/http.dart' as http;
import 'package:sembast/sembast.dart';

import 'database_native.dart' if (dart.library.js_interop) 'database_web.dart';

final database = FutureProvider((ref) => openLibrary());
final _downloads = stringMapStoreFactory.store('downloads');
final savedRefs = StreamProvider((ref) async* {
  final db = await ref.watch(database.future);
  yield* _downloads
      .query()
      .onSnapshots(db)
      .map(
        (rows) => [
          for (final row in rows)
            (
              reference: row.key,
              hebrew: row.value['heReference'] as String? ?? row.key,
            ),
        ],
      );
});

final _client = Provider.autoDispose((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

Future<Uint8List> _get(http.Client client, Uri uri) async {
  final response = await client.get(uri).timeout(const Duration(seconds: 30));
  if (response.statusCode != 200) {
    throw Exception('Sefaria returned HTTP ${response.statusCode}.');
  }
  return response.bodyBytes;
}

class Book {
  const Book(
    this.title,
    this.hebrew,
    this.category,
    this.heCategory, [
    this.searchPath = '',
    this.isCommentary = false,
    this.catalogPath = '',
  ]);
  final String searchPath;
  final String catalogPath;
  final bool isCommentary;
  final String title, hebrew, category, heCategory;
}

List<Book> parseCatalog(Uint8List bytes) {
  final books = <Book>[];
  void visit(
    List nodes,
    String category,
    String heCategory,
    List<String> path,
    List<String> catalogPath,
  ) {
    for (final node in nodes.whereType<Map>()) {
      if (node['contents'] case final List children) {
        visit(
          children,
          category.isEmpty ? node['category'] : category,
          category.isEmpty
              ? node['heCategory'] ?? node['category']
              : heCategory,
          node['searchRoot'] != null
              ? [node['searchRoot']]
              : [...path, node['category']],
          [...catalogPath, node['category']],
        );
      } else if (node['title'] case final String title) {
        books.add(
          Book(
            title,
            node['heTitle'] ?? title,
            category,
            heCategory,
            [...path, title].join('/'),
            node['dependence'] == 'Commentary',
            catalogPath.join('/'),
          ),
        );
      }
    }
  }

  visit(jsonDecode(utf8.decode(bytes)), '', '', [], []);
  return books;
}

final catalog = FutureProvider((ref) async {
  final bytes = await _get(
    ref.watch(_client),
    Uri.https('www.sefaria.org', '/api/index'),
  );
  return compute(parseCatalog, bytes);
});

typedef Json = Map<String, Object?>;

class Passage {
  Passage(
    this.reference,
    this.english,
    this.hebrew,
    this.versions,
    this.next,
    this.previous,
    this.heReference,
    this.singleLevel,
    this.heVersions, {
    this.book = '',
    this.heBook = '',
    this.chapterCount = 0,
    this.path = '',
    this.focus = 0,
  });
  final String reference, versions;
  final List<String> english, hebrew;
  final String? next, previous;
  final String heReference, heVersions;
  final bool singleLevel;
  final String book, heBook, path;
  final int chapterCount, focus;
  String get bookKey =>
      book.isEmpty ? reference.replaceFirst(RegExp(r' \d\S*$'), '') : book;
  String segmentRef(int index) =>
      '$reference${singleLevel ? ' ' : ':'}${index + 1}';

  Json toMap() => {
    'reference': reference,
    'book': book,
    'heBook': heBook,
    'chapterCount': chapterCount,
    'path': path,
    'heReference': heReference,
    'singleLevel': singleLevel,
    'heVersions': heVersions,
    'english': english,
    'hebrew': hebrew,
    'versions': versions,
    'next': next,
    'previous': previous,
  };
  factory Passage.fromMap(Json row) => Passage(
    row['reference'] as String,
    List<String>.from(row['english'] as List),
    List<String>.from(row['hebrew'] as List),
    row['versions'] as String,
    row['next'] as String?,
    row['previous'] as String?,
    row['heReference'] as String? ?? row['reference'] as String,
    row['singleLevel'] == true,
    row['heVersions'] as String? ?? row['versions'] as String,
    book: row['book'] as String? ?? '',
    heBook: row['heBook'] as String? ?? '',
    chapterCount: row['chapterCount'] as int? ?? 0,
    path: row['path'] as String? ?? '',
  );
}

Passage parsePassage(Uint8List bytes) {
  final row = jsonDecode(utf8.decode(bytes)) as Map;
  if (row['error'] != null) throw FormatException(row['error'].toString());
  final depth = row['textDepth'] as int? ?? 2;
  final lengths = row['lengths'] as List? ?? [];
  // Complex indexes report the size of the current node, not the whole work.
  final count = row['isComplex'] == true
      ? 0
      : depth == 1
      ? 1
      : depth >= 2 && lengths.length >= depth - 1
      ? lengths[depth - 2] as int? ?? 0
      : 0;
  List<String> lines(dynamic value) {
    final list = value is List ? value : [if (value is String) value];
    return list.map<String>((line) {
      if (line is! String) {
        throw const FormatException('Choose a more specific section.');
      }
      final fragment = html.parseFragment(line);
      for (final note in fragment.querySelectorAll(
        '.footnote, .footnote-marker',
      )) {
        note.remove();
      }
      return fragment.text?.trim() ?? '';
    }).toList();
  }

  return Passage(
    row['sectionRef'],
    lines(row['text']),
    lines(row['he']),
    [
      row['versionTitle'],
      row['heVersionTitle'],
    ].whereType<String>().join(' · '),
    row['next'],
    row['prev'],
    row['heSectionRef'] ?? row['sectionRef'],
    row['textDepth'] == 1,
    [
      row['heVersionTitleInHebrew'] ?? row['heVersionTitle'],
      row['versionTitleInHebrew'] ?? row['versionTitle'],
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
    book: row['indexTitle'] ?? '',
    heBook: row['heIndexTitle'] ?? '',
    chapterCount: count,
    path: [
      ...?row['categories'],
      if (row['indexTitle'] != null) row['indexTitle'],
    ].join('/'),
    focus:
        row['sections'] is List &&
            row['sections'].length == row['textDepth'] &&
            row['sections'].last is int
        ? row['sections'].last - 1
        : 0,
  );
}

typedef Commentary = ({
  String title,
  String heTitle,
  String hebrew,
  String english,
  String author,
  String heAuthor,
  String period,
  num? periodStart,
});

// Order authors, not individual comments, so each author's source order stays
// intact. Unknown dates follow dated authors; ties retain the API's order.
List<Commentary> commentatorList(List<Commentary> items) {
  final byAuthor = <String, Commentary>{};
  for (final item in items) {
    final year = item.periodStart;
    final previous = byAuthor[item.author];
    if (previous == null ||
        (year != null &&
            (previous.periodStart == null || year < previous.periodStart!))) {
      byAuthor[item.author] = item;
    }
  }
  final authors = byAuthor.values.toList();
  final order = {for (final (i, item) in authors.indexed) item.author: i};
  return authors..sort((a, b) {
    final first = a.periodStart, second = b.periodStart;
    final comparison = first == null
        ? (second == null ? 0 : 1)
        : (second == null ? -1 : first.compareTo(second));
    return comparison == 0
        ? order[a.author]!.compareTo(order[b.author]!)
        : comparison;
  });
}

List<String> commentaryAuthors(List<Commentary> items) =>
    commentatorList(items).map((item) => item.author).toList();

// The links API supplies composition dates, rather than author-era metadata.
// Use those dates to group authors without fetching every author's profile.
String commentaryEra(num? year) => switch (year) {
  null => '',
  < 220 => 'T',
  < 500 => 'A',
  < 1000 => 'G',
  < 1500 => 'RI',
  < 1800 => 'AH',
  _ => 'CO',
};

Map<String, List<String>> commentaryGroups(List<Commentary> items) {
  final groups = <String, List<String>>{};
  for (final item in commentatorList(items)) {
    (groups[commentaryEra(item.periodStart)] ??= []).add(item.author);
  }
  return groups;
}

List<Commentary> parseCommentaries(Uint8List bytes, {bool targum = false}) =>
    _parseCommentaryLinks(_commentaryLinks(bytes, targum), targum: targum);

bool _isTargum(Map link) =>
    link['type'] == 'targum' || link['category'] == 'Targum';

Commentary? parseTargumLink(Map link) =>
    _isTargum(link) ? _parseCommentaryLink(link, targum: true) : null;

List<Map> _commentaryLinks(Uint8List bytes, bool targum) =>
    (jsonDecode(utf8.decode(bytes)) as List)
        .whereType<Map>()
        .where(
          (link) => targum
              ? _isTargum(link)
              : !_isTargum(link) &&
                    (link['type'] == 'commentary' ||
                        link['category'] == 'Commentary'),
        )
        .toList();

List<Commentary> _parseCommentaryLinks(
  List<Map> links, {
  required bool targum,
}) => [for (final link in links) _parseCommentaryLink(link, targum: targum)];

Commentary _parseCommentaryLink(Map link, {required bool targum}) {
  String plain(dynamic value) {
    if (value is List) {
      return value.map(plain).where((s) => s.isNotEmpty).join('\n');
    }
    return value is String ? html.parseFragment(value).text?.trim() ?? '' : '';
  }

  return (
    title: link['sourceRef'] as String,
    heTitle: (link['sourceHeRef'] ?? link['sourceRef']) as String,
    hebrew: plain(link['he']),
    english: plain(link['text']),
    author:
        link['collectiveTitle']?['en'] ??
        link['index_title'] ??
        (targum
            ? (link['sourceRef'] as String).replaceFirst(
                RegExp(r',? \d\S*$'),
                '',
              )
            : link['sourceRef']),
    heAuthor:
        link['collectiveTitle']?['he'] ??
        link['heTitle'] ??
        link['sourceHeRef'] ??
        link['sourceRef'],
    period: link['compDate'] is List
        ? (link['compDate'] as List).join('–')
        : '',
    periodStart: link['compDate'] is List
        ? (link['compDate'] as List)
              .whereType<num>()
              .where((year) => year.isFinite)
              .fold<num?>(null, (earliest, year) {
                return earliest == null || year < earliest ? year : earliest;
              })
        : null,
  );
}

/// Chapter-wide availability, without downloading every commentary's text.
/// The live panel still loads text for the focused segment independently.
class SectionCommentaries {
  const SectionCommentaries(this.authors, this.verses);
  final List<Commentary> authors;
  final Map<String, Set<int>> verses;

  int? next(String author, int index) {
    final later = verses[author]?.where((i) => i > index).toList() ?? [];
    later.sort();
    return later.firstOrNull;
  }
}

SectionCommentaries parseSectionCommentaries(
  Uint8List bytes,
  String section, {
  bool targum = false,
}) {
  final links = _commentaryLinks(bytes, targum);
  final items = _parseCommentaryLinks(links, targum: targum);
  final verses = <String, Set<int>>{};
  final prefix = '$section:';
  for (var i = 0; i < links.length; i++) {
    final link = links[i];
    final anchors =
        link['anchorRefExpanded'] as List? ??
        [if (link['anchorRef'] != null) link['anchorRef']];
    for (final anchor in anchors.whereType<String>()) {
      final separator = anchor.startsWith(prefix) ? prefix : '$section ';
      if (!anchor.startsWith(separator)) continue;
      final verse = int.tryParse(anchor.substring(separator.length));
      if (verse != null && verse > 0) {
        (verses[items[i].author] ??= {}).add(verse - 1);
      }
    }
  }
  return SectionCommentaries(commentatorList(items), verses);
}

Future<Uint8List> _getLinks(Ref ref, String source, {required bool withText}) =>
    _get(
      ref.watch(_client),
      Uri(
        scheme: 'https',
        host: 'www.sefaria.org',
        pathSegments: ['api', 'links', source],
        queryParameters: {'with_text': withText ? '1' : '0'},
      ),
    );

FutureProviderFamily<SectionCommentaries, String> _sectionCommentaries({
  required bool targum,
}) => FutureProvider.autoDispose.family<SectionCommentaries, String>((
  ref,
  section,
) async {
  final bytes = await _getLinks(ref, section, withText: false);
  return compute(
    (data) => parseSectionCommentaries(data, section, targum: targum),
    bytes,
  );
});

final sectionCommentaries = _sectionCommentaries(targum: false);
final sectionTargums = _sectionCommentaries(targum: true);

FutureProviderFamily<List<Commentary>, String> _verseCommentaries({
  required bool targum,
}) => FutureProvider.autoDispose.family<List<Commentary>, String>((
  ref,
  source,
) async {
  final bytes = await _getLinks(ref, source, withText: true);
  return compute((data) => parseCommentaries(data, targum: targum), bytes);
});

final commentaries = _verseCommentaries(targum: false);
final targums = _verseCommentaries(targum: true);

final passage = FutureProvider.autoDispose.family<Passage, String>((
  ref,
  reference,
) async {
  final client = ref.watch(_client);
  final db = await ref.watch(database.future);
  final local = await _downloads.record(reference).get(db);
  if (local != null) return Passage.fromMap(local);
  final uri = Uri(
    scheme: 'https',
    host: 'www.sefaria.org',
    pathSegments: ['api', 'texts', reference],
    queryParameters: {'commentary': '0', 'context': '1'},
  );
  return compute(parsePassage, await _get(client, uri));
});

Future<void> setSaved(Database db, Passage text, bool save) async {
  final record = _downloads.record(text.reference);
  if (save) {
    await record.put(db, text.toMap());
  } else {
    await record.delete(db);
  }
}
