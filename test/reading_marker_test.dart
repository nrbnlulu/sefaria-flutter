import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:sefaria_reader/i18n/strings.g.dart';
import 'package:sefaria_reader/library.dart';
import 'package:sefaria_reader/main.dart';
import 'package:sefaria_reader/study_data.dart';
import 'package:sembast/sembast_memory.dart' hide Finder;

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

Widget reader(Database db, Passage p, {int? index, bool reduced = false}) =>
    TranslationProvider(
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
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!,
          ),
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

Future<void> pumpReadingChange(WidgetTester tester, Database db) async {
  await tester.pump();
  await tester.runAsync(() => journal.find(db));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 180));
}

Future<void> readerMenu(WidgetTester tester, Finder action) async {
  await tester.tap(find.byTooltip(t.readerMenu));
  await tester.pumpAndSettle();
  await tester.tap(action);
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
      final reread = await markReadingInterval(
        db,
        p,
        {'index': 0, 'wordOffset': 0},
        {'index': 0, 'wordOffset': 1},
        passes: {0: true},
      );
      expect(reread.passes, {0: 2});
      await setSegmentsRead(db, p, [1], false);
      saved = (await journal.find(db)).map((r) => r.value).toList();
      expect(readSegments(saved, p.reference, 3), {0, 2});
      expect(sectionCoverage(saved, p.reference), closeTo(2 / 3, .001));
      await db.close();
    },
  );

  testWidgets(
    'fast scrolling skims sources and preserves manual coverage and gaps',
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

      await drag(-540);
      final journalRows = await rows(tester, db);
      final read = readSegments(journalRows, p.reference, 12);
      expect(read, isEmpty);
      expect(
        readingHistory(
          journalRows.firstWhere((r) => r['kind'] == 'reading-passes'),
        )[0]?.skimmed,
        isTrue,
      );
      final focus = find.byKey(const ValueKey('focused-verse-ring'));
      expect(
        find.ancestor(
          of: focus,
          matching: find.byKey(const ValueKey('passage-0')),
        ),
        findsNothing,
      );
      await drag(240);
      expect(readSegments(await rows(tester, db), p.reference, 12), read);

      final list = tester.widget<ScrollablePositionedList>(listFinder);
      list.itemScrollController!.jumpTo(index: 8, alignment: .15);
      await flush(tester, db);
      expect(readSegments(await rows(tester, db), p.reference, 12), read);
      await readerMenu(tester, find.byKey(const ValueKey('reading-map')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('reading-map-skipped')), findsOneWidget);
      await tester.tap(find.byTooltip(t.close));
      await tester.pumpAndSettle();
      await readerMenu(tester, find.text(t.automatic));
      await flush(tester, db);
      await tester.tap(find.byTooltip(t.readerMenu));
      await tester.pumpAndSettle();
      expect(find.text(t.manual), findsOneWidget);
      await tester.tapAt(const Offset(2, 700));
      await tester.pumpAndSettle();
      await drag(-200);
      expect(readSegments(await rows(tester, db), p.reference, 12), read);

      list.itemScrollController!.jumpTo(index: 6);
      await flush(tester, db);
      final margin = find.byKey(const ValueKey('passage-margin-6'));
      // The compact rail toggles the whole passage regardless of line.
      await tester.tapAt(tester.getTopLeft(margin) + const Offset(20, 10));
      await flush(tester, db);
      expect(readSegments(await rows(tester, db), p.reference, 12), {
        ...read,
        6,
      });
      await tester.tapAt(tester.getTopLeft(margin) + const Offset(20, 10));
      await flush(tester, db);
      expect(readSegments(await rows(tester, db), p.reference, 12), read);
      await readerMenu(tester, find.byKey(const ValueKey('mark-through')));
      await flush(tester, db);
      final through = readSegments(await rows(tester, db), p.reference, 12);
      expect(through, containsAll(List.generate(6, (i) => i)));
      expect(through, contains(6));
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
        .getCenter(find.byKey(const ValueKey('reading-horizon')))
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
          tester.getCenter(find.byKey(const ValueKey('reading-horizon'))).dy,
          5,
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
      await tester.binding.setSurfaceSize(const Size(620, 844));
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
      expect(find.text(t.resetReading), findsOneWidget);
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
      await tester.binding.setSurfaceSize(const Size(640, 700));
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
      final firstFullPass = await markReadingInterval(
        db,
        p,
        {'index': 0, 'wordOffset': 0, 'english': false},
        {'index': 0, 'wordOffset': 13, 'english': true},
        passes: {0: true},
      );
      expect(firstFullPass.passes, {0: 1});
      await db.close();
    },
  );

  testWidgets(
    'a jump within prose never fills the skipped prefix, even at end',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(620, 844));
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
    expect(find.text('2/4 · 50%'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await flush(tester, db);
  });

  testWidgets('first and last sources can be read and counted again', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = await newDatabaseFactoryMemory().openDatabase('reading-passes');
    final p = chapter([
      'מילה ראשונה ועוד מילים כדי לבדוק את תחילת הקריאה. ' * 3,
      'המקור האחרון בפרק.',
    ]);
    await tester.pumpWidget(reader(db, p));
    await flush(tester, db);
    final list = find.byKey(const ValueKey('reader-scroll'));
    final horizon = find.byKey(const ValueKey('reading-horizon'));
    RenderEditable editable(int i) => tester
        .state<EditableTextState>(
          find.descendant(
            of: find.byKey(ValueKey('verse-$i-false-0')),
            matching: find.byType(EditableText),
          ),
        )
        .renderEditable;
    double lineY() => tester.getTopLeft(horizon).dy;
    double sourceEnd(int i) {
      final text = editable(i);
      return text.localToGlobal(Offset(0, text.size.height)).dy;
    }

    Future<void> wheel(double delta, {bool settle = true}) async {
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: tester.getTopLeft(list) + const Offset(80, 250),
          scrollDelta: Offset(0, delta),
          kind: PointerDeviceKind.mouse,
        ),
      );
      if (settle) {
        await flush(tester, db);
      } else {
        await pumpReadingChange(tester, db);
      }
    }

    Future<Map<int, ReadingHistory>> history() async => readingHistory(
      (await rows(
        tester,
        db,
      )).where((r) => r['kind'] == 'reading-passes').firstOrNull,
    );

    final first = editable(0);
    expect(
      first
          .localToGlobal(
            first.getLocalRectForCaret(const TextPosition(offset: 0)).center,
          )
          .dy,
      closeTo(lineY(), 2),
    );
    expect(
      lineY() - tester.getTopLeft(list).dy,
      closeTo(tester.getSize(list).height * .32, 1),
    );

    await tester.pump(const Duration(seconds: 3));
    await wheel(sourceEnd(0) - lineY() + 3, settle: false);
    expect(find.text('+1'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('reading-celebration-message')),
      findsNothing,
    );
    await flush(tester, db);
    expect((await history())[0]?.count, 1);
    await wheel(-1000);
    // A real drag can move the first source off the stationary horizon.
    await tester.dragFrom(
      tester.getTopLeft(list) + const Offset(12, 300),
      const Offset(0, -100),
    );
    await flush(tester, db);
    await tester.pump(const Duration(seconds: 3));
    await wheel(sourceEnd(0) - lineY() + 3, settle: false);
    expect(find.text('×2'), findsOneWidget);
    await flush(tester, db);
    expect((await history())[0]?.count, 2);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('passage-read-badge-0')),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );

    await wheel(sourceEnd(1) - lineY() + 3);
    // A single movement across the last source is a skim.
    expect((await history())[1]?.count, 0);
    expect((await history())[1]?.skimmed, isTrue);
    await readerMenu(tester, find.byKey(const ValueKey('reading-map')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reading-map-source-0')));
    await tester.pumpAndSettle();
    expect(find.textContaining(t.readTimes(count: 2)), findsWidgets);
    expect(find.text(t.readAgain), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('reading-map-source-1')));
    await tester.pumpAndSettle();
    expect(find.textContaining(t.skimmed), findsWidgets);
    await tester.tap(find.text(t.startHere));
    await flush(tester, db);
    await tester.pump(const Duration(seconds: 1));
    await wheel(sourceEnd(1) - lineY() + 3);
    expect((await history())[1]?.count, 1);
    expect((await history())[1]?.skimmed, isFalse);
    expect(readSegments(await rows(tester, db), p.reference, 2), {0, 1});

    await readerMenu(tester, find.text(t.resetReading));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, t.resetReading).last);
    await flush(tester, db);
    expect(await history(), isEmpty);
    final saved = await rows(tester, db);
    expect(readSegments(saved, p.reference, 2), isEmpty);
    expect(saved.any((r) => r['kind'] == 'visit'), isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await flush(tester, db);
  });

  for (final reduced in [false, true]) {
    testWidgets('manual and batch celebrations (reduced motion: $reduced)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final db = await newDatabaseFactoryMemory().openDatabase('celebration');
      final p = chapter(['פסוק ראשון', 'פסוק שני', 'פסוק שלישי', 'פסוק רביעי']);
      await tester.pumpWidget(reader(db, p, reduced: reduced));
      await flush(tester, db);
      final margin = find.byKey(const ValueKey('passage-margin-0'));
      await tester.tapAt(tester.getTopLeft(margin) + const Offset(20, 10));
      await pumpReadingChange(tester, db);
      expect(find.text(t.readingCompleted(source: 'א׳')), findsNothing);
      expect(
        find.byKey(const ValueKey('reading-glint-0')),
        reduced ? findsNothing : findsOneWidget,
      );
      expect(find.text('+1'), reduced ? findsNothing : findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await flush(tester, db);
      expect(
        find.byKey(const ValueKey('reading-celebration-message')),
        findsNothing,
      );
      final badge = find.byKey(const ValueKey('passage-read-badge-0'));
      expect(
        find.descendant(of: badge, matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );

      final list = tester.widget<ScrollablePositionedList>(
        find.byKey(const ValueKey('reader-scroll')),
      );
      list.itemScrollController!.jumpTo(index: 3, alignment: .20);
      await flush(tester, db);
      await readerMenu(tester, find.byKey(const ValueKey('mark-through')));
      await pumpReadingChange(tester, db);
      expect(find.text(t.readingBatchCompleted(count: 3)), findsNothing);
      expect(
        find.byKey(const ValueKey('reading-celebration-message')),
        findsNothing,
      );
      expect(find.text('+1'), reduced ? findsNothing : findsWidgets);
      final saved = await rows(tester, db);
      expect(readSegments(saved, p.reference, 4), {0, 1, 2, 3});
      expect(saved.any((r) => r['kind'] == 'reading-passes'), isFalse);

      await tester.pump(const Duration(seconds: 3));
      await flush(tester, db);
      await readerMenu(tester, find.byKey(const ValueKey('reading-map')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('reading-map-source-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.readAgain));
      await flush(tester, db);

      final listFinder = find.byKey(const ValueKey('reader-scroll'));
      final verse = find.byKey(const ValueKey('verse-0-false-0'));
      final end = tester.getBottomLeft(verse).dy;
      final horizon = tester
          .getTopLeft(find.byKey(const ValueKey('reading-horizon')))
          .dy;
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: tester.getTopLeft(listFinder) + const Offset(80, 200),
          scrollDelta: Offset(0, end - horizon + 3),
          kind: PointerDeviceKind.mouse,
        ),
      );
      await pumpReadingChange(tester, db);
      expect(find.text('×2'), reduced ? findsNothing : findsOneWidget);
      final reread = (await rows(
        tester,
        db,
      )).firstWhere((r) => r['kind'] == 'reading-passes');
      expect(readingHistory(reread)[0]?.count, 2);
      await tester.pump(const Duration(seconds: 3));
      await flush(tester, db);
      expect(
        find.descendant(of: badge, matching: find.text('2')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await flush(tester, db);
    });
  }
}
