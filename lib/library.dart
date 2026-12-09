import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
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
});

List<Commentary> parseCommentaries(Uint8List bytes) {
  final links = jsonDecode(utf8.decode(bytes)) as List;
  String plain(dynamic value) {
    if (value is List) {
      return value.map(plain).where((s) => s.isNotEmpty).join('\n');
    }
    return value is String ? html.parseFragment(value).text?.trim() ?? '' : '';
  }

  return [
    for (final link in links.whereType<Map>())
      if (link['type'] == 'commentary' || link['category'] == 'Commentary')
        (
          title: link['sourceRef'] as String,
          heTitle: (link['sourceHeRef'] ?? link['sourceRef']) as String,
          hebrew: plain(link['he']),
          english: plain(link['text']),
          author:
              link['collectiveTitle']?['en'] ??
              link['index_title'] ??
              link['sourceRef'],
          heAuthor:
              link['collectiveTitle']?['he'] ??
              link['heTitle'] ??
              link['sourceHeRef'] ??
              link['sourceRef'],
          period: link['compDate'] is List
              ? (link['compDate'] as List).join('–')
              : '',
        ),
  ];
}

final commentaries = FutureProvider.autoDispose
    .family<List<Commentary>, String>((ref, source) async {
      final uri = Uri(
        scheme: 'https',
        host: 'www.sefaria.org',
        pathSegments: ['api', 'links', source],
        queryParameters: {'with_text': '1'},
      );
      return compute(parseCommentaries, await _get(ref.watch(_client), uri));
    });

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
