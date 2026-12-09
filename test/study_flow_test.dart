import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:sefaria_reader/i18n/strings.g.dart';
import 'package:sefaria_reader/library.dart';
import 'package:sefaria_reader/main.dart';
import 'package:sefaria_reader/study_data.dart';

void main() {
  testWidgets('a daily daf without a Hebrew reference still opens the reader', (
    tester,
  ) async {
    final db = await newDatabaseFactoryMemory().openDatabase('calendar');
    final text = Passage(
      'Arakhin 22a',
      [],
      ['תנא'],
      '',
      null,
      null,
      'ערכין כ״ב א',
      false,
      '',
    );
    await tester.pumpWidget(
      TranslationProvider(
        child: ProviderScope(
          overrides: [
            database.overrideWith((_) => db),
            calendar.overrideWith(
              (_) async => [
                {
                  'title': {'en': 'Daf Yomi', 'he': 'דף יומי'},
                  'ref': 'Arakhin 22',
                  'displayValue': {'en': 'Arakhin 22', 'he': 'ערכין כ״ב'},
                },
              ],
            ),
            passage('Arakhin 22a').overrideWith((_) async => text),
          ],
          child: const ReaderApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('דף יומי'));
    await tester.pumpAndSettle();
    expect(find.text('תנא'), findsOneWidget);
  });
  testWidgets('a topic links to subtopics and saves to the local shelf', (
    tester,
  ) async {
    final db = await newDatabaseFactoryMemory().openDatabase('topics');
    await tester.pumpWidget(
      TranslationProvider(
        child: ProviderScope(
          overrides: [
            database.overrideWith((_) => db),
            calendar.overrideWith((_) async => []),
            catalog.overrideWith((_) async => []),
            topicDetails('chanukkah').overrideWith(
              (_) async => {
                'primaryTitle': {'he': 'חנוכה', 'en': 'Chanukkah'},
                'refs': [],
                'links': {
                  'displays-above': {
                    'links': [
                      {
                        'topic': 'candles',
                        'title': {'he': 'נרות', 'en': 'Candles'},
                      },
                    ],
                  },
                },
              },
            ),
          ],
          child: const ReaderApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('חנוכה'));
    await tester.tap(find.text('חנוכה'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.subtopics));
    await tester.pumpAndSettle();
    expect(find.text('נרות'), findsWidgets);
    await tester.tap(find.byTooltip(t.save));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(t.saved),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('חנוכה'), findsOneWidget);
  });
  testWidgets('jump, annotate and revisit a chapter from Saved on a phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = await newDatabaseFactoryMemory().openDatabase('annotations');
    final text = Passage(
      'Genesis 2',
      [],
      ['וַיְכֻלּוּ'],
      '',
      null,
      null,
      'בראשית ב׳',
      false,
      '',
      book: 'Genesis',
      heBook: 'בראשית',
      chapterCount: 50,
    );
    await tester.pumpWidget(
      TranslationProvider(
        child: ProviderScope(
          overrides: [
            database.overrideWith((_) => db),
            calendar.overrideWith((_) async => []),
            catalog.overrideWith(
              (_) async => [const Book('Genesis', 'בראשית', 'Tanakh', 'תנ״ך')],
            ),
            bookShape('Genesis').overrideWith(
              (_) async => [
                {
                  'title': 'Genesis',
                  'heTitle': 'בראשית',
                  'chapters': [31, 25],
                },
              ],
            ),
            passage('Genesis 2').overrideWith((_) async => text),
          ],
          child: const ReaderApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.jump));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(OutlinedButton).last);
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect(find.text('וַיְכֻלּוּ'), findsOneWidget);
    await tester.tap(find.byTooltip(t.bookmarkSource));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'שיעור');
    await tester.enterText(find.byType(TextField).last, 'הערה מקומית');
    await tester.tap(find.widgetWithText(FilledButton, t.save));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(t.saved),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.notes));
    await tester.pumpAndSettle();
    expect(find.text('הערה מקומית'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'לא קיים');
    await tester.pumpAndSettle();
    expect(find.text('הערה מקומית'), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(t.progress),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(t.streak), findsOneWidget);
  });
  test(
    'bookmarks survive a database reopen; completion is idempotent',
    () async {
      final factory = newDatabaseFactoryMemory();
      var db = await factory.openDatabase('journal');
      final text = Passage(
        'Genesis 1',
        ['Light'],
        ['אור'],
        '',
        null,
        null,
        'בראשית א׳',
        false,
        '',
        book: 'Genesis',
        chapterCount: 50,
      );
      await Future.wait([finishSection(db, text), finishSection(db, text)]);
      await recordVisit(db, text, 0);
      await saveMark(
        db,
        text,
        0,
        group: 'שיעור',
        note: 'שאלה',
        excerpt: 'פירוש',
        commentary: 'Rashi on Genesis 1:1:1',
      );
      await db.close();
      db = await factory.openDatabase('journal');
      final rows = await journal.find(db);
      expect(rows.where((r) => r.value['kind'] == 'read'), hasLength(1));
      expect(rows.where((r) => r.value['kind'] == 'activity'), hasLength(1));
      expect(
        (await journal.record('mark/Rashi on Genesis 1:1:1').get(db))?['note'],
        'שאלה',
      );
      expect(await journal.record('group/שיעור').exists(db), isTrue);
      final scope = ProviderContainer(
        overrides: [database.overrideWith((_) => db)],
      );
      expect(
        (await scope.listen(passage('Genesis 1').future, (_, _) {}).read())
            .hebrew,
        ['אור'],
      );
      scope.dispose();
      await db.close();
    },
  );

  test('the annual plan covers each chapter once in 365 days', () {
    final refs = [for (var i = 0; i < 365; i++) ...planDay(i)];
    expect(refs, hasLength(929));
    expect(refs.toSet(), hasLength(929));
    expect(refs.first, 'Genesis 1');
    expect(refs.last, 'II Chronicles 36');
  });

  testWidgets(
    'phone search opens the matched segment and supports in-chapter find',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = await newDatabaseFactoryMemory().openDatabase('phone');
      final api = SefariaApi(
        MockClient((request) async {
          final path = request.url.path;
          final Object data;
          if (path.endsWith('/search-wrapper')) {
            final args = jsonDecode(request.bodyFields['json']!);
            expect(args['query'], 'אור');
            data = {
              'hits': {
                'hits': [
                  {
                    '_source': {'ref': 'Genesis 1:3', 'heRef': 'בראשית א׳:ג׳'},
                    'highlight': {
                      'exact': ['יהי <b>אור</b>'],
                    },
                  },
                ],
              },
            };
          } else if (path.contains('/name/')) {
            data = {'is_ref': false};
          } else {
            throw StateError('Unexpected $path');
          }
          return http.Response.bytes(utf8.encode(jsonEncode(data)), 200);
        }),
      );
      final text = Passage(
        'Genesis 1',
        [],
        ['א', 'ב', 'יְהִי אוֹר'],
        '',
        null,
        null,
        'בראשית א׳',
        false,
        '',
        focus: 2,
        book: 'Genesis',
        chapterCount: 50,
      );
      await tester.pumpWidget(
        TranslationProvider(
          child: ProviderScope(
            overrides: [
              database.overrideWith((_) => db),
              publicApi.overrideWithValue(api),
              calendar.overrideWith((_) async => []),
              catalog.overrideWith((_) async => []),
              passage('Genesis 1:3').overrideWith((_) async => text),
            ],
            child: const ReaderApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.librarySearch));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'אור');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
      expect(find.text('בראשית א׳:ג׳'), findsWidgets);
      await tester.tap(find.text('בראשית א׳:ג׳').last);
      await tester.pumpAndSettle();
      expect(find.text('יְהִי אוֹר'), findsOneWidget);
      await tester.tap(find.byTooltip(t.find));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'אור');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(find.text('1/1'), findsOneWidget);
    },
  );
}
