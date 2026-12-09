import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:sefaria_reader/i18n/strings.g.dart';
import 'package:sefaria_reader/library.dart';
import 'package:sefaria_reader/main.dart';
import 'package:sefaria_reader/study_data.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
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
