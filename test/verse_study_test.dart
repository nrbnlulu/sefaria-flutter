import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http/testing.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:sefaria_reader/i18n/strings.g.dart';
import 'package:sefaria_reader/library.dart';
import 'package:sefaria_reader/main.dart';
import 'package:sefaria_reader/study_data.dart';

class _StudyApi extends SefariaApi {
  _StudyApi(this.texts)
    : super(MockClient((_) => throw StateError('Unexpected HTTP')));

  final Map<String, List> texts;

  @override
  Future<Map> request(
    List<String> path, {
    Map<String, String>? query,
    Json? body,
  }) async {
    expect(path.take(2), ['v3', 'texts']);
    expect(query, {'version': 'hebrew'});
    return {
      'versions': [
        {
          'text':
              texts[path.last] ?? (throw StateError('Unexpected ${path.last}')),
        },
      ],
    };
  }
}

Future<void> _openStudy(
  WidgetTester tester, {
  required String shortcut,
  required Map<String, List> texts,
  List<Map> calendarItems = const [],
}) async {
  await tester.binding.setSurfaceSize(const Size(430, 920));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final db = await newDatabaseFactoryMemory().openDatabase('verse-study');
  await tester.pumpWidget(
    TranslationProvider(
      child: ProviderScope(
        overrides: [
          database.overrideWith((_) => db),
          publicApi.overrideWithValue(_StudyApi(texts)),
          calendar.overrideWith((_) async => calendarItems),
          passage('Genesis 1').overrideWith(
            (_) async => Passage(
              'Genesis 1',
              [],
              ['בראשית', 'והארץ'],
              '',
              null,
              null,
              'בראשית א׳',
              false,
              '',
            ),
          ),
        ],
        child: const ReaderApp(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(shortcut));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a folded comment is excluded and can be reopened', (
    tester,
  ) async {
    await _openStudy(
      tester,
      shortcut: t.tracker.inline,
      texts: {
        'Rashi on Genesis 1': [
          ['<b>בראשית</b> פירוש ראשון'],
          ['<b>והארץ</b> פירוש שני'],
        ],
      },
    );
    await tester.tap(find.bySemanticsIdentifier('mark-1-1-text'));
    await tester.pumpAndSettle();
    expect(
      find.text(t.tracker.inlineProgress(verses: 1, comments: 0)),
      findsOneWidget,
    );
    expect(find.text(t.tracker.complete), findsNothing);
    await tester.tap(find.bySemanticsIdentifier('fold-1-1-rashi-0'));
    await tester.pumpAndSettle();
    expect(find.text(t.tracker.complete), findsOneWidget);
    expect(find.bySemanticsIdentifier('mark-1-1-rashi-0'), findsNothing);
    await tester.tap(find.bySemanticsIdentifier('unfold-1-1-rashi-0'));
    await tester.pumpAndSettle();
    expect(find.text(t.tracker.complete), findsNothing);
    await tester.tap(find.bySemanticsIdentifier('mark-1-1-rashi-0'));
    await tester.pumpAndSettle();
    expect(
      find.text(t.tracker.inlineProgress(verses: 1, comments: 1)),
      findsOneWidget,
    );
    expect(find.text(t.tracker.complete), findsOneWidget);
  });

  testWidgets('adding Rashi requires a fourth read and preserves all marks', (
    tester,
  ) async {
    const parasha = 'Genesis 44:18-45:1';
    const maftir = 'Numbers 28:9-28:10';
    await _openStudy(
      tester,
      shortcut: t.tracker.weekShort,
      calendarItems: [
        {
          'title': {'en': 'Parashat Hashavua'},
          'displayValue': {'en': 'Vayigash', 'he': 'ויגש'},
          'ref': parasha,
          'heRef': 'בראשית מ״ד:י״ח–מ״ה:א׳',
          'extraDetails': {
            'aliyot': [for (var i = 0; i < 7; i++) parasha, maftir],
          },
        },
      ],
      texts: {
        parasha: [
          ['ויגש', 'אדני'],
          ['ולא'],
        ],
        'Onkelos $parasha': [
          ['וקריב', 'רבוני'],
          ['ולא'],
        ],
        'Rashi on $parasha': [
          [
            ['<b>ויגש</b> פירוש'],
            [],
          ],
          [[]],
        ],
        maftir: ['וביום', 'עלת'],
        'Onkelos $maftir': ['וביומא', 'עלת'],
        'Rashi on $maftir': [[], []],
      },
    );

    Future<void> tapId(String id) async {
      await tester.tap(find.bySemanticsIdentifier(id));
      await tester.pumpAndSettle();
    }

    for (final unit in ['first', 'second', 'onkelos']) {
      await tapId('mark-44-18-$unit');
    }
    expect(find.text('✓ 2+1'), findsOneWidget);
    await tapId('shnayim-onkelos-rashi');
    expect(find.text('✓ 2+1'), findsNothing);
    expect(find.text(t.tracker.unitsRead(done: 3, total: 4)), findsOneWidget);
    expect(find.bySemanticsIdentifier('mark-44-18-onkelos'), findsOneWidget);
    await tapId('mark-44-18-rashi');
    expect(find.text('✓ 2+1+רש״י'), findsOneWidget);
    await tapId('shnayim-onkelos');
    expect(find.bySemanticsIdentifier('mark-44-18-rashi'), findsNothing);
    expect(find.text('✓ 2+1'), findsOneWidget);
    await tapId('shnayim-onkelos-rashi');
    expect(find.text('✓ 2+1+רש״י'), findsOneWidget);
    await tapId('aliyah-8');
    expect(find.bySemanticsIdentifier('mark-28-9-onkelos'), findsOneWidget);
    expect(find.bySemanticsIdentifier('mark-44-18-onkelos'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });
}
