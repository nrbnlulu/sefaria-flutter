import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:sefaria_reader/i18n/strings.g.dart';
import 'package:sefaria_reader/library.dart';
import 'package:sefaria_reader/main.dart';

void main() {
  testWidgets('previous section is reachable from the pinned reader header', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = await newDatabaseFactoryMemory().openDatabase(
      'reader-navigation',
    );
    Passage chapter(int n, int segments) => Passage(
      'Genesis $n',
      [],
      List.generate(segments, (i) => 'פסוק ${i + 1} בפרק $n'),
      '',
      'Genesis ${n + 1}',
      n == 1 ? null : 'Genesis ${n - 1}',
      'בראשית $n',
      false,
      '',
      book: 'Genesis',
      chapterCount: 50,
    );
    await tester.pumpWidget(
      TranslationProvider(
        child: ProviderScope(
          overrides: [
            database.overrideWith((_) => db),
            catalog.overrideWith((_) async => []),
            passage('Genesis 2').overrideWith((_) async => chapter(2, 40)),
            passage('Genesis 1').overrideWith((_) async => chapter(1, 1)),
          ],
          child: const MaterialApp(home: ReaderPage(reference: 'Genesis 2')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final topPrevious = find.byKey(const ValueKey('previous-section-top'));
    expect(topPrevious, findsOneWidget);
    expect(tester.getRect(topPrevious).top, lessThan(120));
    expect(find.text('פסוק 1 בפרק 2'), findsOneWidget);
    // The chapter is long enough that its bottom navigation isn't on screen.
    expect(
      find.widgetWithText(TextButton, t.previous).hitTestable(),
      findsOneWidget,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(topPrevious.hitTestable(), findsOneWidget);
    await tester.tap(topPrevious);
    await tester.pumpAndSettle();
    expect(find.text('פסוק 1 בפרק 1'), findsOneWidget);
    expect(topPrevious, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
