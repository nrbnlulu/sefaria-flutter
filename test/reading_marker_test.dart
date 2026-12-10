import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:sefaria_reader/i18n/strings.g.dart';
import 'package:sefaria_reader/library.dart';
import 'package:sefaria_reader/main.dart';
import 'package:sefaria_reader/study_data.dart';
import 'package:sembast/sembast_memory.dart';

Passage chapter(List<String> text) => Passage(
  'Genesis 1',
  [],
  text,
  '',
  null,
  null,
  'בראשית א׳',
  false,
  '',
  book: 'Genesis',
  heBook: 'בראשית',
  chapterCount: 50,
);

Widget reader(Database db, Passage p, {int? index}) => TranslationProvider(
  child: ProviderScope(
    overrides: [
      database.overrideWith((_) => db),
      catalog.overrideWith((_) async => []),
      passage(p.reference).overrideWith((_) async => p),
    ],
    child: MaterialApp(
      theme: appTheme(Brightness.light),
      locale: const Locale('he'),
      supportedLocales: AppLocaleUtils.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: ReaderPage(reference: p.reference, index: index),
    ),
  ),
);

Future<List<Json>> rows(WidgetTester tester, Database db) async =>
    (await tester.runAsync(() => journal.find(db)))!
        .map((r) => {...r.value, 'id': r.key})
        .toList();

Future<void> flush(WidgetTester tester, Database db) async {
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.runAsync(() => journal.find(db));
  await tester.pumpAndSettle();
}

void main() {
  test(
    'coverage merges, persists gaps, and reverses completion after edits',
    () async {
      final factory = newDatabaseFactoryMemory();
      var db = await factory.openDatabase('coverage');
      final p = chapter(['א', 'ב', 'ג', 'ד']);
      await Future.wait([
        setSegmentsRead(db, p, [0], true),
        setSegmentsRead(db, p, [2], true),
      ]);
      var saved = (await journal.find(db)).map((r) => r.value).toList();
      expect(readSegments(saved, p.reference, 4), {0, 2});
      expect(sectionCoverage(saved, p.reference), .5);
      expect(await journal.record('read/Genesis 1').exists(db), isFalse);
      await db.close();
      db = await factory.openDatabase('coverage');
      saved = (await journal.find(db)).map((r) => r.value).toList();
      expect(readSegments(saved, p.reference, 4), {0, 2});
      await finishSection(db, p);
      expect(await journal.record('read/Genesis 1').exists(db), isTrue);
      await setSegmentsRead(db, p, [1], null);
      expect(await journal.record('read/Genesis 1').exists(db), isFalse);
      saved = (await journal.find(db)).map((r) => r.value).toList();
      expect(readSegments(saved, p.reference, 4), {0, 2, 3});
      await db.close();
    },
  );

  test(
    'legacy completions remain read, but visits do not imply coverage',
    () async {
      final db = await newDatabaseFactoryMemory().openDatabase('legacy');
      final p = chapter(['א', 'ב', 'ג']);
      await recordVisit(db, p, 2, wordOffset: 12);
      var saved = (await journal.find(db)).map((r) => r.value).toList();
      expect(readSegments(saved, p.reference, 3), isEmpty);
      expect(saved.firstWhere((r) => r['kind'] == 'visit')['wordOffset'], 12);
      await putEntry(db, 'read', p.reference, position(p, 0));
      saved = (await journal.find(db)).map((r) => r.value).toList();
      expect(readSegments(saved, p.reference, 3), {0, 1, 2});
      await setSegmentsRead(db, p, [1], false);
      saved = (await journal.find(db)).map((r) => r.value).toList();
      expect(readSegments(saved, p.reference, 3), {0, 2});
      expect(sectionCoverage(saved, p.reference), closeTo(2 / 3, .001));
      await db.close();
    },
  );

  testWidgets(
    'scroll marks passed verses only, preserves rereads and manual gaps',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final db = await newDatabaseFactoryMemory().openDatabase('marker-ui');
      final p = chapter(
        List.generate(
          12,
          (i) => 'פסוק ${i + 1} — בראשית ברא אלהים את השמים ואת הארץ. ' * 2,
        ),
      );
      await tester.pumpWidget(reader(db, p));
      await flush(tester, db);
      expect(readSegments(await rows(tester, db), p.reference, 12), isEmpty);
      final listFinder = find.byKey(const ValueKey('reader-scroll'));
      Future<void> drag(double dy) async {
        await tester.dragFrom(
          tester.getTopLeft(listFinder) + const Offset(12, 300),
          Offset(0, dy),
        );
        await flush(tester, db);
      }

      await drag(-420);
      final read = readSegments(await rows(tester, db), p.reference, 12);
      expect(read, isNotEmpty);
      final focused = tester
          .widget<Text>(find.byKey(const ValueKey('current-passage')))
          .data!;
      expect(focused, isNot(t.currentPassage(verse: 'א׳')));
      await drag(240);
      expect(readSegments(await rows(tester, db), p.reference, 12), read);

      final list = tester.widget<ScrollablePositionedList>(listFinder);
      list.itemScrollController!.jumpTo(index: 8, alignment: .15);
      await flush(tester, db);
      expect(readSegments(await rows(tester, db), p.reference, 12), read);
      await tester.tap(find.byKey(const ValueKey('automatic-reading')));
      await flush(tester, db);
      expect(find.text(t.manual), findsOneWidget);
      await drag(-200);
      expect(readSegments(await rows(tester, db), p.reference, 12), read);

      list.itemScrollController!.jumpTo(index: 6);
      await flush(tester, db);
      await tester.tap(find.byKey(const ValueKey('passage-margin-6')));
      await flush(tester, db);
      expect(readSegments(await rows(tester, db), p.reference, 12), {
        ...read,
        6,
      });
      await tester.tap(find.byKey(const ValueKey('passage-margin-6')));
      await flush(tester, db);
      expect(readSegments(await rows(tester, db), p.reference, 12), read);
      await tester.tap(find.byKey(const ValueKey('mark-through')));
      await flush(tester, db);
      final through = readSegments(await rows(tester, db), p.reference, 12);
      expect(through, containsAll(List.generate(7, (i) => i)));
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byKey(const ValueKey('chapter-coverage')),
            )
            .value,
        through.length / 12,
      );
      expect(
        (await rows(
          tester,
          db,
        )).firstWhere((r) => r['kind'] == 'settings')['auto'],
        isFalse,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await flush(tester, db);
    },
  );

  testWidgets('resume anchors the actual word across reflow and reopening', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = await newDatabaseFactoryMemory().openDatabase('word-resume');
    final text = List.generate(240, (i) => 'מילה$i').join(' ');
    final p = chapter([text, 'סיום הפרק']);
    await tester.pumpWidget(reader(db, p));
    await flush(tester, db);
    final list = find.byKey(const ValueKey('reader-scroll'));
    await tester.dragFrom(
      tester.getTopLeft(list) + const Offset(12, 350),
      const Offset(0, -320),
    );
    await flush(tester, db);
    final visit = (await rows(
      tester,
      db,
    )).firstWhere((r) => r['kind'] == 'visit');
    expect(visit['index'], 0);
    final offset = visit['wordOffset'] as int;
    expect(offset, greaterThan(0));
    expect(text[offset - 1].trim(), isEmpty);
    final before = tester
        .state<EditableTextState>(
          find.descendant(
            of: find.byKey(const ValueKey('verse-0-false-0')),
            matching: find.byType(EditableText),
          ),
        )
        .renderEditable;
    final savedCaret = before.getLocalRectForCaret(
      TextPosition(offset: offset),
    );
    final savedTop = before.localToGlobal(savedCaret.topLeft).dy;
    final readingY = tester.getTopLeft(list).dy + 76;
    expect(savedTop, lessThanOrEqualTo(readingY));
    expect(savedTop + savedCaret.height, greaterThanOrEqualTo(readingY));

    void expectWordAtLine() {
      final editable = tester
          .state<EditableTextState>(
            find.descendant(
              of: find.byKey(const ValueKey('verse-0-false-0')),
              matching: find.byType(EditableText),
            ),
          )
          .renderEditable;
      final caret = editable.getLocalRectForCaret(TextPosition(offset: offset));
      expect(
        editable.localToGlobal(caret.topLeft).dy,
        closeTo(tester.getTopLeft(list).dy + 76, 2),
      );
    }

    await tester.binding.setSurfaceSize(const Size(840, 740));
    await flush(tester, db);
    expectWordAtLine();
    expect(
      (await rows(
        tester,
        db,
      )).firstWhere((r) => r['kind'] == 'visit')['wordOffset'],
      offset,
    );
    await tester.pumpWidget(const SizedBox());
    await flush(tester, db);
    await tester.binding.setSurfaceSize(const Size(320, 700));
    await tester.pumpWidget(reader(db, p));
    await flush(tester, db);
    expectWordAtLine();
    expect(readSegments(await rows(tester, db), p.reference, 2), isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await flush(tester, db);
  });

  testWidgets('chapter map renders partial coverage and opens the chapter', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = await newDatabaseFactoryMemory().openDatabase('chapter-map');
    final p = chapter(['פסוק ראשון', 'פסוק שני', 'פסוק שלישי', 'פסוק רביעי']);
    await tester.runAsync(() => setSegmentsRead(db, p, [0, 2], true));
    await tester.pumpWidget(
      TranslationProvider(
        child: ProviderScope(
          overrides: [
            database.overrideWith((_) => db),
            catalog.overrideWith((_) async => []),
            calendar.overrideWith((_) async => []),
            passage(p.reference).overrideWith((_) async => p),
          ],
          child: const ReaderApp(),
        ),
      ),
    );
    await flush(tester, db);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(t.progress),
      ),
    );
    await flush(tester, db);
    final cell = find.byKey(const ValueKey('chapter-cell-Genesis 1'));
    await tester.ensureVisible(cell);
    final fill = tester.widget<FractionallySizedBox>(
      find.descendant(of: cell, matching: find.byType(FractionallySizedBox)),
    );
    expect(fill.heightFactor, .5);
    await tester.tap(cell);
    await flush(tester, db);
    expect(find.byType(ReaderPage), findsOneWidget);
    expect(find.text(t.passagesRead(read: 2, total: 4)), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await flush(tester, db);
  });
}
