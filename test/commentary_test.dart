import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:sefaria_reader/i18n/strings.g.dart';
import 'package:sefaria_reader/library.dart';
import 'package:sefaria_reader/main.dart';
import 'package:sefaria_reader/study_data.dart';
import 'package:sembast/sembast_memory.dart' hide Finder;
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

void main() {
  List<Commentary> parse(List<Map<String, dynamic>> links) =>
      parseCommentaries(Uint8List.fromList(utf8.encode(jsonEncode(links))));

  Map<String, dynamic> link(
    String author, {
    dynamic dates,
    String segment = '1',
  }) => {
    'type': 'commentary',
    'sourceRef': '$author on Genesis 1:1:$segment',
    'collectiveTitle': {'en': author, 'he': author},
    'compDate': dates,
    'he': 'פירוש $author $segment',
  };

  test('commentary authors are chronological, with undated authors last', () {
    final items = parse([
      link('Undated'),
      link('Modern', dates: [1800, 1850]),
      link('Ramban', dates: [1246, 1270]),
      link('Rashi', dates: [1075, 1105]),
      link('Ancient', dates: [-200, -100]),
      link('Rashi', dates: [1075, 1105], segment: '2'),
      link('Also modern', dates: [1800, 1900]),
      link('Empty dates', dates: []),
      link('Invalid dates', dates: ['unknown']),
    ]);
    expect(commentaryAuthors(items), [
      'Ancient',
      'Rashi',
      'Ramban',
      'Modern',
      'Also modern',
      'Undated',
      'Empty dates',
      'Invalid dates',
    ]);
    expect(
      items.where((item) => item.author == 'Rashi').map((item) => item.title),
      ['Rashi on Genesis 1:1:1', 'Rashi on Genesis 1:1:2'],
    );
    expect(items[3].period, '1075–1105');
    expect(commentaryAuthors([]), isEmpty);
  });

  test('an author uses the earliest available date across their comments', () {
    expect(
      commentaryAuthors(
        parse([
          link('Rashi'),
          link('Ramban', dates: [1246, 1270]),
          link('Rashi', dates: [1105, 1075], segment: '2'),
        ]),
      ),
      ['Rashi', 'Ramban'],
    );
  });

  test('period groups are chronological and keep undated authors separate', () {
    expect(
      commentaryGroups(
        parse([
          link('Unknown'),
          link('Modern', dates: [1950, 2000]),
          link('Rashi'),
          link('Acharon', dates: [1600, 1700]),
          link('Ramban', dates: [1246, 1270]),
          link('Rashi', dates: [1075, 1105], segment: '2'),
          link('Gaon', dates: [900, 950]),
          link('Amora', dates: [300, 400]),
          link('Tanna', dates: [100, 200]),
        ]),
      ),
      {
        'T': ['Tanna'],
        'A': ['Amora'],
        'G': ['Gaon'],
        'RI': ['Rashi', 'Ramban'],
        'AH': ['Acharon'],
        'CO': ['Modern'],
        '': ['Unknown'],
      },
    );
    expect(commentaryGroups([]), isEmpty);
  });

  test('reading line uses crossing segment in either scroll direction', () {
    const positions = [
      ItemPosition(index: 0, itemLeadingEdge: -.3, itemTrailingEdge: .1),
      ItemPosition(index: 1, itemLeadingEdge: .1, itemTrailingEdge: .5),
      ItemPosition(index: 2, itemLeadingEdge: .5, itemTrailingEdge: 1.1),
      ItemPosition(index: 3, itemLeadingEdge: 1.1, itemTrailingEdge: 1.4),
    ];
    expect(readingLineIndex(positions, 3, .25), 1);
    expect(readingLineIndex(positions.reversed, 3, .25), 1);
    expect(readingLineIndex(positions, 3, 0), 0);
    expect(readingLineIndex(positions, 0, .25), isNull);
  });

  test(
    'chapter availability respects expanded anchors and actual next verse',
    () {
      final index = parseSectionCommentaries(
        Uint8List.fromList(
          utf8.encode(
            jsonEncode([
              {
                ...link('Ramban', dates: [1246, 1270]),
                'anchorRefExpanded': [
                  'Genesis 1:1',
                  'Genesis 1:2',
                  'Genesis 2:1',
                ],
              },
              {...link('Ramban', segment: '2'), 'anchorRef': 'Genesis 1:5'},
              {...link('Rashi'), 'anchorRef': 'Genesis 1:3'},
              {'type': 'quotation', 'sourceRef': 'Other'},
            ]),
          ),
        ),
        'Genesis 1',
      );
      expect(index.verses['Ramban'], {0, 1, 4});
      expect(index.next('Ramban', 2), 4);
      expect(index.next('Ramban', 4), isNull);
      expect(index.next('Missing', 0), isNull);
      expect(index.authors.map((a) => a.author), ['Ramban', 'Rashi']);
    },
  );

  testWidgets(
    'live panel follows the reading line and retains the author through gaps',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final db = await newDatabaseFactoryMemory().openDatabase(
        'live-commentary',
      );
      final rashi = parse([
        link('רש״י', dates: [1075, 1105]),
      ]).single;
      final ramban = parse([
        link('רמב״ן', dates: [1246, 1270]),
      ]).single;
      final pending = Completer<List<Commentary>>();
      final sources = [rashi, ramban];
      await tester.pumpWidget(
        TranslationProvider(
          child: ProviderScope(
            overrides: [
              database.overrideWith((_) => db),
              catalog.overrideWith((_) async => []),
              passage('Genesis 1').overrideWith(
                (_) async => Passage(
                  'Genesis 1',
                  [],
                  List.generate(
                    8,
                    (i) => 'פסוק ${i + 1} — טקסט ארוך לקריאה ולגלילה. ' * 2,
                  ),
                  '',
                  null,
                  null,
                  'בראשית א׳',
                  false,
                  '',
                ),
              ),
              sectionCommentaries('Genesis 1').overrideWith(
                (_) async => SectionCommentaries(sources, {
                  'רש״י': {0, 1, 2, 3, 4, 5, 6, 7},
                  'רמב״ן': {0, 1, 4, 5},
                }),
              ),
              for (var i = 0; i < 8; i++)
                commentaries('Genesis 1:${i + 1}').overrideWith((_) async {
                  if (i == 6) return pending.future;
                  return [
                    rashi,
                    if ({0, 1, 4, 5}.contains(i)) ramban,
                  ];
                }),
            ],
            child: MaterialApp(
              theme: appTheme(Brightness.light),
              locale: const Locale('he'),
              supportedLocales: AppLocaleUtils.supportedLocales,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: const ReaderPage(reference: 'Genesis 1'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('verse-0-false-0')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('reading-horizon')), findsOneWidget);
      expect(find.byKey(const ValueKey('reading-line')), findsNothing);
      final picker = find.byKey(const ValueKey('choose-commentator'));
      Finder inPicker(String text) =>
          find.descendant(of: picker, matching: find.text(text));
      expect(inPicker('רש״י'), findsOneWidget);
      expect(inPicker('· א׳:א׳'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('next-commentator')));
      await tester.pumpAndSettle();
      expect(inPicker('רמב״ן'), findsOneWidget);
      final list = tester.widget<ScrollablePositionedList>(
        find.byKey(const ValueKey('reader-scroll')),
      );
      list.itemScrollController!.jumpTo(index: 2);
      await tester.pumpAndSettle();
      expect(inPicker('· א׳:ג׳'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('no-commentary-on-verse')),
        findsOneWidget,
      );
      expect(find.textContaining('הפירוש הבא שלו: פסוק ה׳'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('commentary-follow-toggle')),
        findsNothing,
      );
      list.itemScrollController!.jumpTo(index: 4);
      await tester.pumpAndSettle();
      expect(inPicker('· א׳:ה׳'), findsOneWidget);
      // A real upward drag changes focus and keeps the selected author.
      await tester.drag(
        find.byKey(const ValueKey('reader-scroll')),
        const Offset(0, 210),
      );
      await tester.pumpAndSettle();
      expect(inPicker('· א׳:ה׳'), findsNothing);
      expect(inPicker('רמב״ן'), findsOneWidget);
      // Bring the passage into the compact text pane and tap its first line.
      list.itemScrollController!.jumpTo(index: 3);
      await tester.pumpAndSettle();
      await tester.tapAt(
        tester.getTopLeft(find.byKey(const ValueKey('verse-3-false-0'))) +
            const Offset(20, 16),
      );
      await tester.pumpAndSettle();
      expect(inPicker('· א׳:ד׳'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('previous-commentator')));
      await tester.pumpAndSettle();
      expect(inPicker('רש״י'), findsOneWidget);
      // An older request finishing must never replace a newer focused passage.
      list.itemScrollController!.jumpTo(index: 6);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(inPicker('· א׳:ז׳'), findsOneWidget);
      list.itemScrollController!.jumpTo(index: 7);
      await tester.pumpAndSettle();
      pending.complete([ramban]);
      await tester.pumpAndSettle();
      expect(inPicker('· א׳:ח׳'), findsOneWidget);
      expect(find.text('פירוש רש״י 1'), findsOneWidget);
      await tester.binding.setSurfaceSize(const Size(840, 740));
      await tester.pumpAndSettle();
      final articleRect = tester.getRect(
        find.byKey(const ValueKey('reader-scroll')),
      );
      final panelRect = tester.getRect(
        find.byKey(const ValueKey('live-connections')),
      );
      expect(articleRect.top, panelRect.top);
      expect(articleRect.overlaps(panelRect), isFalse);
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.takeException(), isNull);
      // Resize can move the reading line; flush its debounced local visit.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      await tester.runAsync(() => journal.find(db));
    },
  );

  test(
    'pinned commentators survive reopening and stay separate from follows',
    () async {
      final factory = newDatabaseFactoryMemory();
      var db = await factory.openDatabase('commentator-pins');
      final item = parse([
        link('Rashi', dates: [1075, 1105]),
      ]).single;
      await putEntry(db, 'follow', 'rashi', {'name': 'Rashi'});
      await setCommentatorPinned(db, item, true);
      await db.close();
      db = await factory.openDatabase('commentator-pins');
      expect(
        (await journal.record('commentator/Rashi').get(db))?['author'],
        'Rashi',
      );
      await setCommentatorPinned(db, item, false);
      expect(await journal.record('commentator/Rashi').exists(db), isFalse);
      expect(await journal.record('follow/rashi').exists(db), isTrue);
      await db.close();
    },
  );

  testWidgets(
    'picker searches quoted names and groups authors chronologically',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final db = await newDatabaseFactoryMemory().openDatabase(
        'commentary-order',
      );
      final items = parse([
        link('מודרני', dates: [1950, 2000]),
        link('ללא תאריך'),
        link('רמב״ן', dates: [1246, 1270]),
        link('רש״י', dates: [1075, 1105]),
        link('קדום', dates: [500, 600]),
        link('מלבי״ם', dates: [1840, 1870]),
      ]);
      await tester.pumpWidget(
        TranslationProvider(
          child: ProviderScope(
            overrides: [
              database.overrideWith((_) => db),
              catalog.overrideWith((_) async => []),
              passage('Genesis 1').overrideWith(
                (_) async => Passage(
                  'Genesis 1',
                  [],
                  ['טקסט לדוגמה'],
                  '',
                  null,
                  null,
                  'בראשית א׳',
                  false,
                  '',
                ),
              ),
              commentaries('Genesis 1:1').overrideWith((_) async => items),
              sectionCommentaries(
                'Genesis 1',
              ).overrideWith((_) async => SectionCommentaries(items, const {})),
            ],
            child: MaterialApp(
              theme: appTheme(Brightness.light),
              locale: const Locale('he'),
              supportedLocales: AppLocaleUtils.supportedLocales,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: const ReaderPage(reference: 'Genesis 1'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('טקסט לדוגמה'));
      await tester.pumpAndSettle();
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.text('פירוש קדום 1'), findsOneWidget);
      expect(find.text('1/6'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('previous-commentator')),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const ValueKey('next-commentator')));
      await tester.pumpAndSettle();
      expect(find.text('פירוש רש״י 1'), findsOneWidget);
      expect(find.text('2/6'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('choose-commentator')));
      await tester.pumpAndSettle();
      final rishonim = find.byKey(const ValueKey('commentator-era-RI'));
      expect(rishonim, findsOneWidget);
      // Rishonim start closed, even if the current commentator is in this era.
      expect(find.byKey(const ValueKey('commentator-row-רש״י')), findsNothing);
      await tester.tap(rishonim);
      await tester.pumpAndSettle();
      final rashi = find.byKey(const ValueKey('commentator-row-רש״י'));
      final ramban = find.byKey(const ValueKey('commentator-row-רמב״ן'));
      expect(tester.widget<ListTile>(rashi).selected, isTrue);
      expect(
        tester.getTopLeft(rashi).dy,
        lessThan(tester.getTopLeft(ramban).dy),
      );
      final search = find.byKey(const ValueKey('commentator-search'));
      await tester.enterText(search, 'רשי');
      await tester.pumpAndSettle();
      expect(rashi, findsOneWidget);
      expect(ramban, findsNothing);
      await tester.enterText(search, 'מלבים');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('commentator-row-מלבי״ם')),
        findsOneWidget,
      );
      await tester.enterText(search, 'אין כזה');
      await tester.pumpAndSettle();
      expect(find.text(t.noCommentatorMatches), findsOneWidget);
      await tester.enterText(search, 'מלבים');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('commentator-row-מלבי״ם')));
      await tester.pumpAndSettle();
      expect(find.text('פירוש מלבי״ם 1'), findsOneWidget);
      expect(find.text('4/6'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('next-commentator')));
      await tester.pumpAndSettle();
      expect(find.text('פירוש מודרני 1'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('next-commentator')));
      await tester.pumpAndSettle();
      expect(find.text('פירוש ללא תאריך 1'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('next-commentator')))
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const ValueKey('previous-commentator')));
      await tester.pumpAndSettle();
      expect(find.text('פירוש מודרני 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'favourites can be edited and a commentary note keeps its source',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final db = await newDatabaseFactoryMemory().openDatabase(
        'commentary-notes',
      );
      final items = parse([
        link('רש״י', dates: [1075, 1105]),
        link('רמב״ן', dates: [1246, 1270]),
        link('רש״י', dates: [1075, 1105], segment: '2'),
      ]);
      await tester.pumpWidget(
        TranslationProvider(
          child: ProviderScope(
            overrides: [
              database.overrideWith((_) => db),
              catalog.overrideWith((_) async => []),
              passage('Genesis 1').overrideWith(
                (_) async => Passage(
                  'Genesis 1',
                  [],
                  ['טקסט לדוגמה'],
                  '',
                  null,
                  null,
                  'בראשית א׳',
                  false,
                  '',
                ),
              ),
              commentaries('Genesis 1:1').overrideWith((_) async => items),
              sectionCommentaries(
                'Genesis 1',
              ).overrideWith((_) async => SectionCommentaries(items, const {})),
            ],
            child: MaterialApp(
              theme: appTheme(Brightness.dark),
              locale: const Locale('he'),
              supportedLocales: AppLocaleUtils.supportedLocales,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: const ReaderPage(reference: 'Genesis 1'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('טקסט לדוגמה'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('choose-commentator')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('edit-commentator-pins')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('commentator-era-RI')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ListTile>(
              find.byKey(const ValueKey('commentator-row-רש״י')),
            )
            .selectedTileColor!
            .computeLuminance(),
        lessThan(.2),
      );
      await tester.tap(find.byKey(const ValueKey('pin-commentator-רמב״ן')));
      await tester.pumpAndSettle();
      expect(
        await tester.runAsync(
          () => journal.record('commentator/רמב״ן').exists(db),
        ),
        isTrue,
      );
      await tester.tap(find.byKey(const ValueKey('edit-commentator-pins')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('commentator-row-רמב״ן')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ChoiceChip, 'רמב״ן'), findsNothing);
      expect(find.text('פירוש רמב״ן 1'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, t.save), findsNothing);
      // Favourites remain in the picker, leaving more room for moving text.
      await tester.tap(find.byKey(const ValueKey('previous-commentator')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('choose-commentator')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'רמב״ן'));
      await tester.pumpAndSettle();
      expect(find.text('פירוש רמב״ן 1'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('commentary-note-רמב״ן on Genesis 1:1:1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('commentary-note-רמב״ן on Genesis 1:1:1')),
      );
      await tester.pumpAndSettle();
      expect(find.text(t.newNote), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('note-input')),
        'הערה על הרמב״ן',
      );
      await tester.tap(find.widgetWithText(FilledButton, t.saveNote));
      await tester.pumpAndSettle();
      final notes = await tester.runAsync(() => journal.find(db));
      final noteRow = notes!.singleWhere(
        (row) => row.value['kind'] == 'annotation',
      );
      final note = noteRow.value;
      expect(note['source'], 'רמב״ן on Genesis 1:1:1');
      expect(note['note'], 'הערה על הרמב״ן');
      expect(note['excerpt'], 'פירוש רמב״ן 1');
      expect(note['ref'], 'Genesis 1');
      expect(annotationCommentary(note)?.title, 'רמב״ן on Genesis 1:1:1');
      await tester.tap(find.byKey(const ValueKey('companion-collapse')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(t.readerMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.myNotes));
      await tester.pumpAndSettle();
      expect(find.text('הערה על הרמב״ן'), findsOneWidget);
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.edit));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('note-input')),
        'הערה מעודכנת על הרמב״ן',
      );
      await tester.tap(find.widgetWithText(FilledButton, t.saveNote));
      await tester.pumpAndSettle();
      final updated = await tester.runAsync(
        () => journal.record(noteRow.key).get(db),
      );
      expect(updated?['note'], 'הערה מעודכנת על הרמב״ן');
      expect(updated?['source'], 'רמב״ן on Genesis 1:1:1');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('translations open inline and follow the reading position', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = await newDatabaseFactoryMemory().openDatabase('translations');
    final response = Completer<Map>();
    Map<String, dynamic> targum(String author, String name, int verse) => {
      'category': 'Targum',
      'type': 'targum',
      'sourceRef': '$author Genesis 1:$verse',
      'sourceHeRef': '$name, בראשית א׳:$verse',
      'collectiveTitle': {'en': author, 'he': name},
      'anchorRef': 'Genesis 1:$verse',
      'compDate': [author == 'Onkelos' ? 100 : 400],
      'he': '<b>נוסח</b> $name $verse',
      'text': 'English translation $verse',
    };
    final links = [
      for (var verse = 1; verse <= 4; verse++) ...[
        targum('Onkelos', 'אונקלוס', verse),
        if (verse != 2) targum('Jerusalem', 'ירושלמי', verse),
      ],
      link('Rashi'),
    ];
    final sectionBytes = Uint8List.fromList(utf8.encode(jsonEncode(links)));
    addTearDown(() {
      if (!response.isCompleted) response.complete({'links': [], 'topics': []});
    });
    await tester.pumpWidget(
      TranslationProvider(
        child: ProviderScope(
          overrides: [
            database.overrideWith((_) => db),
            catalog.overrideWith((_) async => []),
            passage('Genesis 1').overrideWith(
              (_) async => Passage(
                'Genesis 1',
                ['After two years, Pharaoh dreamed…'],
                List.generate(
                  4,
                  (i) => 'פסוק ${i + 1} — טקסט ארוך לקריאה ולגלילה. ' * 2,
                ),
                '',
                null,
                null,
                'בראשית א׳',
                false,
                '',
              ),
            ),
            for (var verse = 1; verse <= 4; verse++) ...[
              commentaries('Genesis 1:$verse').overrideWith((_) async => []),
              targums('Genesis 1:$verse').overrideWith(
                (_) async => parseCommentaries(
                  Uint8List.fromList(
                    utf8.encode(
                      jsonEncode([
                        ...links.where(
                          (link) => link['anchorRef'] == 'Genesis 1:$verse',
                        ),
                        link('Rashi'),
                      ]),
                    ),
                  ),
                  targum: true,
                ),
              ),
            ],
            sectionCommentaries('Genesis 1')
                .overrideWith((_) async => const SectionCommentaries([], {})),
            sectionTargums('Genesis 1').overrideWith(
              (_) async => parseSectionCommentaries(
                sectionBytes,
                'Genesis 1',
                targum: true,
              ),
            ),
            related('Genesis 1:1').overrideWith((_) => response.future),
          ],
          child: MaterialApp(
            theme: appTheme(Brightness.dark),
            locale: const Locale('he'),
            supportedLocales: AppLocaleUtils.supportedLocales,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const ReaderPage(reference: 'Genesis 1'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('verse-0-false-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.sources));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final loader = find.byType(CircularProgressIndicator);
    expect(loader, findsOneWidget);
    expect(tester.getSize(loader), const Size(28, 28));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('live-connections')),
        matching: find.byType(LinearProgressIndicator),
      ),
      findsNothing,
    );
    expect(
      tester.widget<CircularProgressIndicator>(loader).semanticsLabel,
      'טוען…',
    );
    response.complete({
      'links': [
        targum('Onkelos', 'אונקלוס', 1),
        {
          'category': 'Midrash',
          'sourceRef': 'Bereshit Rabbah 1:1',
          'sourceHeRef': 'בראשית רבה א׳:א׳',
        },
      ],
      'topics': [],
    });
    await tester.pumpAndSettle();
    await tester.tap(find.text('אונקלוס, בראשית א׳:1'));
    await tester.pumpAndSettle();
    expect(find.byType(ReaderPage), findsOneWidget);
    expect(find.text('נוסח אונקלוס 1'), findsOneWidget);
    expect(find.text('בראשית רבה א׳:א׳'), findsNothing);
    expect(find.textContaining('After two years'), findsNothing);
    expect(find.textContaining('English translation'), findsNothing);
    expect(find.textContaining('Rashi'), findsNothing);
    expect(
      find.byKey(const ValueKey('commentary-follow-toggle')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey('choose-commentator')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('commentator-row-Jerusalem')));
    await tester.pumpAndSettle();
    expect(find.text('נוסח ירושלמי 1'), findsOneWidget);

    final reader = find.byKey(const ValueKey('reader-scroll'));
    final companion = find.byKey(const ValueKey('live-connections'));
    final controls = find.byKey(const ValueKey('compact-reader-bar'));
    expect(
      tester.getRect(controls).bottom,
      lessThanOrEqualTo(tester.getRect(reader).top),
    );
    expect(tester.getRect(companion).top, tester.getRect(reader).bottom);
    final controller = tester
        .widget<ScrollablePositionedList>(reader)
        .itemScrollController!;
    final half = tester.getSize(companion).height;
    await tester.tap(find.byKey(const ValueKey('companion-handle')));
    await tester.pumpAndSettle();
    expect(tester.getSize(companion).height, greaterThan(half));
    await tester.tap(find.byKey(const ValueKey('companion-collapse')));
    await tester.pumpAndSettle();
    expect(tester.getSize(companion).height, lessThan(half));
    expect(find.text('נוסח ירושלמי 1'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('companion-handle')));
    await tester.pumpAndSettle();
    expect(tester.getSize(companion).height, half);
    await tester.tap(find.byKey(const ValueKey('companion-pin')));
    await tester.pumpAndSettle();
    controller.jumpTo(index: 1);
    await tester.pumpAndSettle();
    expect(find.text('נוסח ירושלמי 1'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('companion-follow-current')));
    await tester.pumpAndSettle();
    expect(find.text('נוסח ירושלמי 1'), findsNothing);
    expect(
      find.textContaining(t.noTargumOnVerse(author: 'ירושלמי', verse: 'ב׳')),
      findsOneWidget,
    );
    expect(
      find.textContaining(t.nextTargumOnVerse(verse: 'ג׳')),
      findsOneWidget,
    );
    controller.jumpTo(index: 2);
    await tester.pumpAndSettle();
    expect(find.text('נוסח ירושלמי 3'), findsOneWidget);
    await tester.tap(find.bySemanticsIdentifier('companion-tab-0'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('companion-tab-1'));
    await tester.pumpAndSettle();
    expect(find.text('נוסח ירושלמי 3'), findsOneWidget);
    await tester.binding.setSurfaceSize(const Size(840, 740));
    await tester.pumpAndSettle();
    expect(tester.getRect(companion).top, tester.getRect(reader).bottom);
    expect(
      find.text('נוסח ירושלמי 3'),
      findsOneWidget,
      reason: tester
          .widgetList<Text>(
            find.descendant(of: companion, matching: find.byType(Text)),
          )
          .map((text) => text.data)
          .join(' | '),
    );
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('a Hebrew source opens its own commentary', (tester) async {
    final db = await databaseFactoryMemory.openDatabase('commentary');
    final text = Passage(
      'Genesis 1',
      ['English passage'],
      ['טקסט לדוגמה'],
      '',
      null,
      null,
      'בראשית א׳',
      false,
      '',
    );
    final links = parseCommentaries(
      Uint8List.fromList(
        utf8.encode(
          jsonEncode([
            {'type': 'quotation', 'sourceRef': 'Other'},
            {
              'type': 'commentary',
              'sourceRef': 'Rashi on Genesis 1:1:1',
              'sourceHeRef': 'רש״י על בראשית',
              'he': ['<b>פירוש</b> לדוגמה'],
              'text': 'English comment',
            },
          ]),
        ),
      ),
    );
    await tester.pumpWidget(
      TranslationProvider(
        child: ProviderScope(
          overrides: [
            database.overrideWith((_) => db),
            calendar.overrideWith((_) async => []),
            catalog.overrideWith((_) async => []),
            savedRefs.overrideWith((_) => Stream.value([])),
            passage('Genesis 1').overrideWith((_) async => text),
            commentaries('Genesis 1:1').overrideWith((_) async => links),
            sectionCommentaries(
              'Genesis 1',
            ).overrideWith((_) async => SectionCommentaries(links, const {})),
          ],
          child: const ReaderApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.text('המשך ללמוד'))),
      TextDirection.rtl,
    );
    await tester.tap(find.text('לקריאת בראשית א׳'));
    await tester.pumpAndSettle();
    expect(find.text('English passage'), findsNothing);
    await tester.tap(find.text('טקסט לדוגמה'));
    await tester.pumpAndSettle();
    expect(find.textContaining('רש״י על בראשית'), findsWidgets);
    expect(find.text('פירוש לדוגמה'), findsOneWidget);
    expect(find.text('English comment'), findsNothing);
  });
}
