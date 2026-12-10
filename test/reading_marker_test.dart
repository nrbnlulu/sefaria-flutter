import 'dart:io';

import 'package:flutter/gestures.dart';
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

Passage chapter(List<String> text, {List<String> english = const []}) =>
    Passage(
      'Genesis 1',
      english,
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
      final margin = find.byKey(const ValueKey('passage-margin-6'));
      // The heading toggles the passage; taps beside text toggle that line.
      await tester.tapAt(tester.getTopLeft(margin) + const Offset(20, 10));
      await flush(tester, db);
      expect(readSegments(await rows(tester, db), p.reference, 12), {
        ...read,
        6,
      });
      await tester.tapAt(tester.getTopLeft(margin) + const Offset(20, 10));
      await flush(tester, db);
      expect(readSegments(await rows(tester, db), p.reference, 12), read);
      await tester.tap(find.byKey(const ValueKey('mark-through')));
      await flush(tester, db);
      final through = readSegments(await rows(tester, db), p.reference, 12);
      expect(through, containsAll(List.generate(6, (i) => i)));
      expect(through, isNot(contains(6)));
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byKey(const ValueKey('chapter-coverage')),
            )
            .value,
        sectionCoverage(await rows(tester, db), p.reference),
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
    final readingY = tester
        .getCenter(find.byKey(const ValueKey('reading-line')))
        .dy;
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
        editable.localToGlobal(caret.center).dy,
        closeTo(
          tester.getCenter(find.byKey(const ValueKey('reading-line'))).dy,
          2,
        ),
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

  test(
    'word ranges persist interior gaps and update fractional coverage',
    () async {
      final factory = newDatabaseFactoryMemory();
      var db = await factory.openDatabase('word-coverage');
      final p = chapter(['אחד שני שלישי רביעי חמישי']);
      await setWordsRead(db, p, 0, false, 0, 7, true);
      await setWordsRead(db, p, 0, false, 20, 25, true);
      var records = (await journal.find(db)).map((r) => r.value).toList();
      expect(readSegments(records, p.reference, 1), isEmpty);
      expect(readWordRanges(records, p, 0, false), [
        (start: 0, end: 8),
        (start: 20, end: 25),
      ]);
      expect(sectionCoverage(records, p.reference), .6);
      await db.close();
      db = await factory.openDatabase('word-coverage');
      records = (await journal.find(db)).map((r) => r.value).toList();
      expect(sectionCoverage(records, p.reference), .6);
      await setWordsRead(db, p, 0, false, 8, 20, true);
      expect(await journal.record('read/Genesis 1').exists(db), isTrue);
      await setWordsRead(db, p, 0, false, 8, 14, false);
      records = (await journal.find(db)).map((r) => r.value).toList();
      expect(await journal.record('read/Genesis 1').exists(db), isFalse);
      expect(sectionCoverage(records, p.reference), .8);
      await setSegmentsRead(db, p, [0], false);
      records = (await journal.find(db)).map((r) => r.value).toList();
      expect(readWordRanges(records, p, 0, false), isEmpty);
      expect(sectionCoverage(records, p.reference), 0);
      await db.close();
    },
  );

  testWidgets(
    'real long prose tracks words with wheel, manual gaps and reflow',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final db = await newDatabaseFactoryMemory().openDatabase('real-prose');
      // Sefaria: Ner Mitzvah, Volume I:7 (the long passage in the report).
      final text = File('test/fixtures/ner_mitzvah_7.txt')
          .readAsStringSync()
          .trim();
      final p = chapter([text]);
      await tester.pumpWidget(reader(db, p));
      await flush(tester, db);
      expect(find.text(t.automatic), findsOneWidget);
      final list = find.byKey(const ValueKey('reader-scroll'));
      Future<void> wheel(double dy) async {
        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: tester.getTopLeft(list) + const Offset(80, 250),
            scrollDelta: Offset(0, dy),
            kind: PointerDeviceKind.mouse,
          ),
        );
        await flush(tester, db);
      }

      int offset(List<Json> data) =>
          data.firstWhere((r) => r['kind'] == 'visit')['wordOffset'] as int;
      double progress() => tester
          .widget<LinearProgressIndicator>(
            find.byKey(const ValueKey('chapter-coverage')),
          )
          .value!;
      void expectWordAtLine(int offset) {
        final editable = tester
            .state<EditableTextState>(
              find.descendant(
                of: find.byKey(const ValueKey('verse-0-false-0')),
                matching: find.byType(EditableText),
              ),
            )
            .renderEditable;
        final caret = editable.getLocalRectForCaret(
          TextPosition(offset: offset),
        );
        expect(
          editable.localToGlobal(caret.center).dy,
          closeTo(
            tester.getCenter(find.byKey(const ValueKey('reading-line'))).dy,
            2,
          ),
        );
      }

      await wheel(220);
      var data = await rows(tester, db);
      final first = offset(data);
      expect(first, greaterThan(0));
      expect(readWordRanges(data, p, 0, false), [(start: 0, end: first)]);
      expect(progress(), greaterThan(0));
      expect(progress(), lessThan(1));
      expect(
        tester.getSize(find.byKey(const ValueKey('reading-line'))),
        const Size(10, 10),
      );
      final wordChip = find.byKey(const ValueKey('current-reading-word'));
      expect(wordChip, findsOneWidget);
      expect(
        find.descendant(
          of: wordChip,
          matching: find.text(
            text
                .substring(first)
                .split(' ')
                .first
                .replaceAll(RegExp(r'[.,:"()״׳]'), ''),
          ),
        ),
        findsOneWidget,
      );
      final atFirst = tester.widget<SelectableText>(
        find.byKey(const ValueKey('verse-0-false-0')),
      );
      expect(
        atFirst.textSpan!.children!.cast<TextSpan>().any(
          (s) => s.style?.decoration == TextDecoration.underline,
        ),
        isTrue,
      );
      final beforeHide = progress();
      await tester.tap(find.byTooltip(t.hideReadingHorizon));
      await flush(tester, db);
      expect(find.byKey(const ValueKey('reading-horizon')), findsNothing);
      expect(progress(), beforeHide);
      await tester.tap(find.byTooltip(t.showReadingHorizon));
      await flush(tester, db);
      expect(find.byKey(const ValueKey('reading-horizon')), findsOneWidget);
      expect(find.text('איפוס'), findsNothing);
      await wheel(180);
      data = await rows(tester, db);
      final second = offset(data);
      expect(second, greaterThan(first));
      expect(readWordRanges(data, p, 0, false), [(start: 0, end: second)]);
      final beforeBack = progress();
      await wheel(-120);
      expect(progress(), beforeBack);
      await tester.tap(find.byKey(const ValueKey('automatic-reading')));
      await flush(tester, db);
      expect(find.byKey(const ValueKey('current-reading-word')), findsNothing);
      await wheel(440);
      data = await rows(tester, db);
      final skippedTo = offset(data);
      expect(skippedTo, greaterThan(second));
      expect(progress(), beforeBack);
      await tester.tap(find.byKey(const ValueKey('automatic-reading')));
      await flush(tester, db);
      await wheel(180);
      data = await rows(tester, db);
      final afterGap = offset(data);
      expect(readWordRanges(data, p, 0, false), [
        (start: 0, end: second),
        (start: skippedTo, end: afterGap),
      ]);

      // Only read words are grey, even though this is still the same passage.
      final selectable = tester.widget<SelectableText>(
        find.byKey(const ValueKey('verse-0-false-0')),
      );
      final spans = selectable.textSpan!.children!.cast<TextSpan>().toList();
      expect(spans.any((s) => s.style?.color?.a == .64), isTrue);
      expect(spans.any((s) => s.style?.color == null), isTrue);

      // Mark-through fills the gap but stops at the current word, not the end.
      await tester.tap(find.byKey(const ValueKey('automatic-reading')));
      await flush(tester, db);
      await tester.tap(find.byKey(const ValueKey('mark-through')));
      await flush(tester, db);
      data = await rows(tester, db);
      expect(readWordRanges(data, p, 0, false), [(start: 0, end: afterGap)]);
      expect(readSegments(data, p.reference, 1), isEmpty);
      final beforeReflow = progress();
      await tester.tap(find.byKey(const ValueKey('automatic-reading')));
      await flush(tester, db);
      await tester.binding.setSurfaceSize(const Size(700, 740));
      await flush(tester, db);
      data = await rows(tester, db);
      expect(offset(data), afterGap);
      expect(progress(), beforeReflow);
      expectWordAtLine(afterGap);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip(t.settings));
      await tester.pumpAndSettle();
      final slider = find.byType(Slider).first;
      await tester.tapAt(
        tester.getTopLeft(slider) +
            Offset(tester.getSize(slider).width * .75, 20),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(t.close));
      await flush(tester, db);
      data = await rows(tester, db);
      expect(offset(data), afterGap);
      expect(progress(), beforeReflow);
      expectWordAtLine(afterGap);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await flush(tester, db);
      await tester.binding.setSurfaceSize(const Size(320, 700));
      await tester.pumpWidget(reader(db, p));
      await flush(tester, db);
      data = await rows(tester, db);
      expect(offset(data), afterGap);
      expect(progress(), beforeReflow);
      expectWordAtLine(afterGap);
      expect(tester.takeException(), isNull);
      final editable = tester
          .state<EditableTextState>(
            find.descendant(
              of: find.byKey(const ValueKey('verse-0-false-0')),
              matching: find.byType(EditableText),
            ),
          )
          .renderEditable;
      final margin = find.byKey(const ValueKey('passage-margin-0'));
      final point = Offset(
        tester.getCenter(margin).dx,
        tester.getCenter(find.byKey(const ValueKey('reading-line'))).dy + 120,
      );
      final line = editable.getLineAtOffset(
        editable.getPositionForPoint(
          Offset(
            editable.localToGlobal(Offset.zero).dx + editable.size.width / 2,
            point.dy,
          ),
        ),
      );
      final lineStart = readingWordStart(text, line.start);
      final lineEnd = readingWordStart(text, line.end);
      await tester.tapAt(point);
      await flush(tester, db);
      expect(readWordRanges(await rows(tester, db), p, 0, false), [
        (start: 0, end: afterGap),
        (start: lineStart, end: lineEnd),
      ]);
      await tester.tapAt(point);
      await flush(tester, db);
      expect(readWordRanges(await rows(tester, db), p, 0, false), [
        (start: 0, end: afterGap),
      ]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await flush(tester, db);
    },
  );

  test(
    'bilingual scrolling keeps each word range in its own language',
    () async {
      final db = await newDatabaseFactoryMemory().openDatabase(
        'bilingual-words',
      );
      final p = chapter(['אחד שני שלישי'], english: ['one two three']);
      await markReadingInterval(
        db,
        p,
        {'index': 0, 'wordOffset': 4, 'english': false},
        {'index': 0, 'wordOffset': 4, 'english': true},
      );
      var data = (await journal.find(db)).map((r) => r.value).toList();
      expect(readWordRanges(data, p, 0, false), [(start: 4, end: 13)]);
      expect(readWordRanges(data, p, 0, true), [(start: 0, end: 4)]);
      expect(sectionCoverage(data, p.reference), closeTo(2 / 3, .001));
      await markReadingInterval(
        db,
        p,
        {'index': 0, 'wordOffset': 4, 'english': true},
        {'index': 0, 'wordOffset': 0, 'english': false},
      );
      data = (await journal.find(db)).map((r) => r.value).toList();
      expect(readWordRanges(data, p, 0, false), [(start: 4, end: 13)]);
      await markReadingInterval(
        db,
        p,
        {'index': 0, 'wordOffset': 4, 'english': true},
        {'index': 0, 'wordOffset': 13, 'english': true},
      );
      data = (await journal.find(db)).map((r) => r.value).toList();
      expect(readSegments(data, p.reference, 1), {0});
      await db.close();
    },
  );

  testWidgets(
    'a jump within prose never fills the skipped prefix, even at end',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final db = await newDatabaseFactoryMemory().openDatabase('prose-jump');
      final p = chapter([
        File('test/fixtures/ner_mitzvah_7.txt').readAsStringSync().trim(),
      ]);
      await tester.pumpWidget(reader(db, p));
      await flush(tester, db);
      final list = find.byKey(const ValueKey('reader-scroll'));
      final scrollable = tester.state<ScrollableState>(
        find.descendant(of: list, matching: find.byType(Scrollable)).first,
      );
      scrollable.position.jumpTo(500);
      await flush(tester, db);
      var data = await rows(tester, db);
      final skippedTo =
          data.firstWhere((r) => r['kind'] == 'visit')['wordOffset'] as int;
      expect(skippedTo, greaterThan(0));
      expect(readWordRanges(data, p, 0, false), isEmpty);
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: tester.getTopLeft(list) + const Offset(80, 250),
          scrollDelta: const Offset(0, 100000),
          kind: PointerDeviceKind.mouse,
        ),
      );
      await flush(tester, db);
      data = await rows(tester, db);
      expect(readWordRanges(data, p, 0, false), [
        (start: skippedTo, end: p.hebrew[0].length),
      ]);
      expect(readSegments(data, p.reference, 1), isEmpty);
      expect(sectionCoverage(data, p.reference), lessThan(1));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await flush(tester, db);
    },
  );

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
