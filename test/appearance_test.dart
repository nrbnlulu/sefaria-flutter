import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:sefaria_reader/i18n/strings.g.dart';
import 'package:sefaria_reader/library.dart';
import 'package:sefaria_reader/main.dart';
import 'package:sefaria_reader/study_data.dart';

void main() {
  testWidgets('appearance switches live, persists and follows the system', (
    tester,
  ) async {
    final db = await newDatabaseFactoryMemory().openDatabase('appearance');
    final platform = tester.binding.platformDispatcher;
    platform.platformBrightnessTestValue = Brightness.light;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    Widget app(int key) => TranslationProvider(
      child: ProviderScope(
        key: ValueKey(key),
        overrides: [
          database.overrideWith((_) => db),
          calendar.overrideWith((_) async => []),
          catalog.overrideWith((_) async => []),
        ],
        child: const ReaderApp(),
      ),
    );
    Brightness brightness() =>
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness;
    await tester.pumpWidget(app(1));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.light);
    await tester.tap(find.byTooltip(t.appearance));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.darkTheme));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
    await tester.tap(find.text(t.close));
    await tester.pumpAndSettle();
    await tester.pumpWidget(app(2));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
    final pref = await tester.runAsync(
      () => journal.record('preference/theme').get(db),
    );
    expect(pref?['mode'], 'dark');
    await tester.tap(find.byTooltip(t.appearance));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.lightTheme));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.light);
    await tester.tap(find.text(t.systemTheme));
    await tester.pumpAndSettle();
    platform.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
    expect(tester.takeException(), isNull);
  });

  test('dark palette maintains readable primary and secondary text', () {
    final theme = appTheme(Brightness.dark);
    double contrast(Color a, Color b) {
      final values = [a.computeLuminance(), b.computeLuminance()]..sort();
      return (values.last + .05) / (values.first + .05);
    }

    expect(
      contrast(theme.colorScheme.onSurface, theme.colorScheme.surface),
      greaterThan(7),
    );
    expect(
      contrast(theme.colorScheme.primary, theme.scaffoldBackgroundColor),
      greaterThan(4.5),
    );
    expect(
      contrast(
        Colors.white,
        theme.filledButtonTheme.style!.backgroundColor!.resolve({})!,
      ),
      greaterThan(4.5),
    );
  });
}
