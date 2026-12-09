import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:sefaria_reader/library.dart';

void main() {
  test('a saved section can be reopened locally and removed', () async {
    final db = await databaseFactoryMemory.openDatabase('reader-test');
    final scope = ProviderContainer(
      overrides: [database.overrideWith((_) => db)],
    );
    try {
      final parsed = parsePassage(
        Uint8List.fromList(
          utf8.encode(
            jsonEncode({
              'sectionRef': 'Genesis 1',
              'text': ['In <b>the beginning</b><i class="footnote">note</i>'],
              'he': ['בְּרֵאשִׁית'],
              'next': 'Genesis 2',
            }),
          ),
        ),
      );
      await setSaved(db, parsed, true);
      scope.listen(savedRefs, (_, _) {});
      expect(await scope.read(savedRefs.future), [
        (reference: 'Genesis 1', hebrew: 'Genesis 1'),
      ]);
      final restored = await scope
          .listen(passage('Genesis 1').future, (_, _) {})
          .read();
      expect(restored.english.single, 'In the beginning');
      expect(restored.hebrew, parsed.hebrew);
      expect(restored.next, 'Genesis 2');
      await setSaved(db, restored, false);
      scope.invalidate(savedRefs);
      expect(await scope.read(savedRefs.future), isEmpty);
    } finally {
      scope.dispose();
      await db.close();
    }
  });
}
