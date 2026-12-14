import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:sefaria_reader/i18n/strings.g.dart';
import 'package:sefaria_reader/library.dart';
import 'package:sefaria_reader/main.dart';
import 'package:sefaria_reader/study_data.dart';

final source = Passage(
  'Genesis 1',
  ['God created light'],
  ['בראשית ברא אלהים'],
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

void main() {
  test('biblical accents use a complete Hebrew font, not mixed-font marks', () {
    expect(hebrewFont('וַיַּ֧רְא אֱלֹהִ֛ים'), 'Noto Serif Hebrew');
    expect(hebrewFont('בראשית'), 'Frank Ruhl Libre');
  });
  test(
    'annotations preserve independent ranges and survive reopening',
    () async {
      final factory = newDatabaseFactoryMemory();
      var db = await factory.openDatabase('annotations');
      for (final end in [6, 10]) {
        await saveAnnotation(
          db,
          source,
          0,
          text: source.hebrew.first.substring(0, end),
          note: 'note $end',
          color: 2,
          group: 'שבת',
          start: 0,
          end: end,
          english: false,
        );
      }
      await db.close();
      db = await factory.openDatabase('annotations');
      final rows = (await journal.find(db))
          .where((r) => r.value['kind'] == 'annotation')
          .toList();
      expect(rows, hasLength(2));
      expect(rows.first.value['color'], 2);
      expect(rows.map((r) => r.value['end']), containsAll([6, 10]));
      expect(
        await stringMapStoreFactory
            .store('downloads')
            .record('Genesis 1')
            .exists(db),
        isTrue,
      );
      await expectLater(
        saveAnnotation(
          db,
          source,
          0,
          text: 'wrong',
          note: '',
          color: 0,
          group: '',
          start: 0,
          end: 6,
          english: false,
        ),
        throwsArgumentError,
      );
      await db.close();
    },
  );

  test(
    'commentary annotations retain their own text and source after reopening',
    () async {
      final factory = newDatabaseFactoryMemory();
      var db = await factory.openDatabase('commentary-annotations');
      const Commentary comment = (
        title: 'Rashi on Genesis 1:1:2',
        heTitle: 'רש״י על בראשית א׳:א׳:ב׳',
        hebrew: 'פירוש על התורה',
        english: 'A commentary',
        author: 'Rashi',
        heAuthor: 'רש״י',
        period: '1075–1105',
        periodStart: 1075,
      );
      for (final english in [false, true]) {
        final text = english ? comment.english : comment.hebrew;
        await saveAnnotation(
          db,
          source,
          0,
          text: text,
          note: 'note',
          color: 2,
          group: '',
          start: 0,
          end: text.length,
          english: english,
          commentary: comment,
        );
      }
      await db.close();
      db = await factory.openDatabase('commentary-annotations');
      final notes = (await journal.find(db))
          .where((row) => row.value['kind'] == 'annotation')
          .toList();
      expect(notes, hasLength(2));
      final old = notes.firstWhere((row) => row.value['english'] == false);
      final restored = annotationCommentary(old.value)!;
      expect(restored.title, comment.title);
      expect(restored.hebrew, comment.hebrew);
      await saveAnnotation(
        db,
        source,
        0,
        id: old.key,
        text: restored.hebrew,
        note: 'edited',
        color: 3,
        group: '',
        start: 0,
        end: restored.hebrew.length,
        english: false,
        commentary: restored,
      );
      final edited = (await journal.record(old.key).get(db))!;
      expect(edited['source'], comment.title);
      expect(edited['label'], comment.heTitle);
      expect(edited['note'], 'edited');
      await expectLater(
        saveAnnotation(
          db,
          source,
          0,
          text: source.hebrew.first,
          note: '',
          color: 0,
          group: '',
          start: 0,
          end: source.hebrew.first.length,
          english: false,
          commentary: comment,
        ),
        throwsArgumentError,
      );
      await db.close();
    },
  );

  testWidgets('note editor saves color, collection, edits and deletes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = await newDatabaseFactoryMemory().openDatabase('note-editor');
    await tester.pumpWidget(
      TranslationProvider(
        child: ProviderScope(
          overrides: [
            database.overrideWith((_) => db),
            passage('Genesis 1').overrideWith((_) async => source),
            catalog.overrideWith((_) async => []),
          ],
          child: const MaterialApp(home: ReaderPage(reference: 'Genesis 1')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(t.readerMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.newNote));
    await tester.pumpAndSettle();
    expect(find.text(t.newNote), findsOneWidget);
    expect(find.textContaining('חברותא'), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('note-input')),
      'הערה על האור',
    );
    await tester.tap(find.bySemanticsLabel(t.green));
    await tester.scrollUntilVisible(
      find.byTooltip(t.newCollection),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip(t.newCollection));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(t.newCollection));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'שיעור שבת');
    await tester.tap(find.widgetWithText(FilledButton, t.save));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, t.saveNote));
    await tester.pumpAndSettle();
    final stored = (await tester.runAsync(() => journal.find(db)))!
        .singleWhere((r) => r.value['kind'] == 'annotation');
    expect(stored.value['note'], 'הערה על האור');
    expect(stored.value['color'], 2);
    expect(stored.value['group'], 'שיעור שבת');
    await tester.tap(find.byTooltip(t.readerMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.myNotes));
    await tester.pumpAndSettle();
    expect(find.text('הערה על האור'), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.edit));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('note-input')), 'תיקון');
    await tester.tap(find.widgetWithText(FilledButton, t.saveNote));
    await tester.pumpAndSettle();
    expect(find.text('תיקון'), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.remove));
    await tester.pumpAndSettle();
    expect(find.text('תיקון'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
