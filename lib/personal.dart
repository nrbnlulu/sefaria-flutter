part of 'main.dart';

Future<void> editMark(
  BuildContext c,
  WidgetRef ref,
  Passage p,
  int index, {
  Commentary? comment,
}) async {
  final rows = ref.read(entries).value ?? [];
  final key = comment?.title ?? p.segmentRef(index);
  final old = rows.where((r) => r['id'] == 'mark/$key').firstOrNull;
  final heText = index < p.hebrew.length ? p.hebrew[index] : '';
  final en = index < p.english.length ? p.english[index] : '';
  final excerpt = comment == null
      ? (heText.isNotEmpty ? heText : en)
      : _commentText(comment, Language.hebrew);
  final result = await _markForm(c, rows, old);
  if (result == null || !c.mounted) return;
  await writeLocal(
    c,
    ref,
    (db) => saveMark(
      db,
      p,
      index,
      group: result.group,
      note: result.note,
      excerpt: excerpt,
      commentary: comment?.title,
      heCommentary: comment?.heTitle,
    ),
  );
}

typedef _Annotation = ({String group, String note});
Future<_Annotation?> _markForm(BuildContext c, List<Json> rows, Json? old) =>
    showDialog<_Annotation>(
      context: c,
      builder: (ctx) => HookBuilder(
        builder: (_) {
          final group = useTextEditingController(
            text: old?['group'] as String?,
          );
          final note = useTextEditingController(text: old?['note'] as String?);
          final t = c.t;
          return AlertDialog(
            title: Text(t.bookmarkSource),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: group,
                    decoration: InputDecoration(labelText: t.collection),
                  ),
                  Wrap(
                    spacing: 4,
                    children: [
                      for (final g in byKind(rows, 'group'))
                        ActionChip(
                          label: Text('${g['name']}'),
                          onPressed: () => group.text = '${g['name']}',
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: note,
                    minLines: 2,
                    maxLines: 5,
                    decoration: InputDecoration(labelText: t.note),
                  ),
                  Text(t.local),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(t.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, (
                  group: group.text.trim(),
                  note: note.text.trim(),
                )),
                child: Text(t.save),
              ),
            ],
          );
        },
      ),
    );

class _Saved extends HookConsumerWidget {
  const _Saved();
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final tab = useState(0);
    final group = useState('');
    final search = useTextEditingController();
    final needle = useListenable(search).text.toLowerCase().trim();
    bool matches(Iterable<Object?> values) =>
        values.whereType<String>().any((v) => v.toLowerCase().contains(needle));
    final t = c.t;
    final downloads = ref.watch(savedRefs);
    return asyncBody(ref.watch(entries), (rows) {
      if (tab.value == 1) {
        return Column(
          children: [
            Padding(
              padding: inset,
              child: _SearchTabs(
                [
                  t.bookmarks,
                  '${t.myNotes} · ${_annotations(rows).length}',
                  t.history,
                ],
                tab.value,
                (v) => tab.value = v,
              ),
            ),
            const Expanded(child: NotesList()),
          ],
        );
      }
      final marks = byKind(rows, 'mark');
      final groups = byKind(
        rows,
        'group',
      ).map((r) => r['name'] as String).toList();
      final items =
          (tab.value == 2
                  ? byKind(rows, 'visit')
                  : marks
                        .where(
                          (r) =>
                              (group.value.isEmpty ||
                                  r['group'] == group.value) &&
                              (tab.value != 1 || r['note'] != ''),
                        )
                        .toList())
              .where((r) => matches(r.values))
              .toList();
      final topics = tab.value == 0 && group.value.isEmpty
          ? rows
                .where(
                  (r) =>
                      (r['kind'] == 'topic' || r['kind'] == 'author') &&
                      matches(r.values),
                )
                .toList()
          : <Json>[];
      final offline = tab.value == 0 && group.value.isEmpty
          ? downloads.value
                    ?.where((r) => matches([r.hebrew, r.reference]))
                    .toList() ??
                []
          : [];
      return ListView.builder(
        padding: inset,
        itemCount: 1 + items.length + offline.length + topics.length,
        itemBuilder: (_, i) {
          if (i == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: '${t.find} · ${t.saved}',
                    suffixIcon: needle.isEmpty
                        ? null
                        : IconButton(
                            tooltip: t.clear,
                            onPressed: search.clear,
                            icon: const Icon(Icons.clear),
                          ),
                  ),
                ),
                _SearchTabs(
                  [
                    t.bookmarks,
                    '${t.myNotes} · ${_annotations(rows).length}',
                    t.history,
                  ],
                  tab.value,
                  (v) => tab.value = v,
                ),
                if (tab.value != 2)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        choices(
                          [
                            '${t.allItems} · ${marks.length}',
                            for (final g in groups)
                              '$g · ${marks.where((r) => r['group'] == g).length}',
                          ],
                          groups.indexOf(group.value) + 1,
                          (i) => group.value = i == 0 ? '' : groups[i - 1],
                        ),
                        IconButton(
                          tooltip: t.newCollection,
                          icon: const Icon(Icons.add),
                          onPressed: () async {
                            final name = await showDialog<String>(
                              context: c,
                              builder: (ctx) => HookBuilder(
                                builder: (_) {
                                  final input = useTextEditingController();
                                  return AlertDialog(
                                    title: Text(t.newCollection),
                                    content: TextField(
                                      controller: input,
                                      autofocus: true,
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx),
                                        child: Text(t.cancel),
                                      ),
                                      FilledButton(
                                        onPressed: () => Navigator.pop(
                                          ctx,
                                          input.text.trim(),
                                        ),
                                        child: Text(t.save),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            );
                            if (name != null && name.isNotEmpty && c.mounted) {
                              await writeLocal(
                                c,
                                ref,
                                (db) =>
                                    putEntry(db, 'group', name, {'name': name}),
                              );
                              group.value = name;
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                if (items.isEmpty && offline.isEmpty && topics.isEmpty) empty(),
                if (tab.value == 0 && downloads.hasError)
                  TextButton(
                    onPressed: () => ref.invalidate(savedRefs),
                    child: Text(t.savedError),
                  ),
              ],
            );
          }
          if (i > items.length + offline.length) {
            final topic = topics[i - items.length - offline.length - 1];
            return Card(
              child: ListTile(
                leading: Icon(
                  topic['kind'] == 'author' ? Icons.person_outline : Icons.tag,
                ),
                title: Text(recordTitle(c, topic)),
                onTap: () => push(
                  c,
                  topic['kind'] == 'author'
                      ? _AuthorPage(
                          slug: topic['slug'] as String,
                          initial: {
                            'title_he': topic['he'],
                            'title_en': topic['ref'],
                          },
                        )
                      : _Topic(slug: topic['slug'] as String),
                ),
                trailing: IconButton(
                  tooltip: t.remove,
                  onPressed: () => writeLocal(c, ref, (db) async {
                    await journal.record(topic['id'] as String).delete(db);
                  }),
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
            );
          }
          if (i > items.length) {
            final item = offline[i - items.length - 1];
            return Card(
              child: ListTile(
                leading: const Icon(Icons.offline_pin_outlined),
                title: Text(he(c) ? item.hebrew : item.reference),
                onTap: () => openText(c, item.reference),
                trailing: IconButton(
                  tooltip: t.remove,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => writeLocal(c, ref, (db) async {
                    await stringMapStoreFactory
                        .store('downloads')
                        .record(item.reference)
                        .delete(db);
                  }),
                ),
              ),
            );
          }
          final row = items[i - 1];
          final visit = tab.value == 2;
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: InkWell(
              onTap: () {
                if (visit) {
                  openText(c, row['ref'] as String);
                  return;
                }
                sheet<void>(
                  c,
                  Builder(
                    builder: (ctx) => ListView(
                      padding: inset,
                      children: [
                        Text(
                          '${he(c) ? row['label'] : row['source']}',
                          style: serif,
                        ),
                        SelectableText(
                          '${row['excerpt']}',
                          style: sourceStyle('${row['excerpt']}')
                              .copyWith(fontSize: 20, height: 1.55),
                        ),
                        if ('${row['note'] ?? ''}'.isNotEmpty)
                          Text(
                            '${row['note']}',
                            style: TextStyle(color: tone(c, amber)),
                          ),
                        FilledButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            openText(
                              c,
                              row['ref'] as String,
                              index: row['index'] as int?,
                            );
                          },
                          child: Text(t.sourceText),
                        ),
                      ],
                    ),
                  ),
                );
              },
              child: panel(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            visit
                                ? recordTitle(c, row)
                                : '${he(c) ? row['label'] : row['source']}',
                            style: TextStyle(
                              color: tone(c, navy),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(dateLabel(c, row)),
                        PopupMenuButton<String>(
                          onSelected: (action) async {
                            if (action == 'remove') {
                              await writeLocal(c, ref, (db) async {
                                await journal
                                    .record(row['id'] as String)
                                    .delete(db);
                              });
                              return;
                            }
                            final result = await _markForm(c, rows, row);
                            if (result != null && c.mounted) {
                              await writeLocal(
                                c,
                                ref,
                                (db) => db.transaction((txn) async {
                                  await journal
                                      .record(row['id'] as String)
                                      .update(txn, {
                                        'group': result.group,
                                        'note': result.note,
                                      });
                                  if (result.group.isNotEmpty) {
                                    await journal
                                        .record('group/${result.group}')
                                        .put(txn, {
                                          'kind': 'group',
                                          'name': result.group,
                                          'time': DateTime.now()
                                              .millisecondsSinceEpoch,
                                        });
                                  }
                                }),
                              );
                            }
                          },
                          itemBuilder: (_) => [
                            if (!visit)
                              PopupMenuItem(value: 'edit', child: Text(t.edit)),
                            PopupMenuItem(
                              value: 'remove',
                              child: Text(t.remove),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (!visit)
                      Text(
                        '${row['excerpt']}',
                        style: sourceStyle('${row['excerpt']}')
                            .copyWith(fontSize: 18),
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (visit)
                      Text(
                        '${t.verse} ${number(c, (row['index'] as int) + 1)}',
                      ),
                    if ('${row['note'] ?? ''}'.isNotEmpty)
                      Text(
                        '${row['note']}',
                        style: TextStyle(color: tone(c, amber)),
                      ),
                    if ('${row['group'] ?? ''}'.isNotEmpty)
                      Text('${row['group']}'),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }, () => ref.invalidate(entries));
  }
}

int dayKey(DateTime day) =>
    DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

class _Progress extends ConsumerWidget {
  const _Progress();
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t;
    return asyncBody(ref.watch(entries), (rows) {
      final read = byKind(rows, 'read');
      final visits = byKind(rows, 'visit');
      final settings = byKind(rows, 'settings').firstOrNull;
      final plan = byKind(rows, 'plan').firstOrNull;
      final now = DateTime.now();
      final today = dayKey(now);
      int dayOf(Json r) =>
          dayKey(DateTime.fromMillisecondsSinceEpoch(r['time'] as int));
      final week = today - now.weekday % 7;
      final counts = List.generate(
        7,
        (i) => read.where((r) => dayOf(r) == week + i).length,
      );
      final days = {
        for (final r in [...byKind(rows, 'activity'), ...read, ...visits])
          dayOf(r),
      };
      var streak = 0;
      for (
        var i = days.contains(today) ? today : today - 1;
        days.contains(i);
        i--
      ) {
        streak++;
      }
      final books = {
        for (final r in [
          ...read.reversed,
          ...byKind(rows, 'coverage').reversed,
          ...visits.reversed,
        ])
          r['book'] as String: r,
      };
      final bookNames = ref.watch(catalog).value ?? [];
      return ListView(
        padding: inset,
        children: [
          panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(t.streak, style: const TextStyle(color: Colors.white70)),
                Text(
                  '$streak ${t.days}',
                  style: serif.copyWith(color: Colors.white, fontSize: 36),
                ),
                Text(
                  '${t.week}: ${counts.fold(0, (a, b) => a + b)} ${t.chapters}',
                  style: const TextStyle(color: Colors.white),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < 7; i++)
                      Column(
                        children: [
                          Tooltip(
                            message: '${counts[i]} ${t.chapters}',
                            child: Container(
                              width: 12,
                              height:
                                  4 +
                                  44 *
                                      counts[i] /
                                      math.max(1, counts.reduce(math.max)),
                              decoration: BoxDecoration(
                                color: week + i == today
                                    ? Colors.amber
                                    : Colors.white70,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          Text(
                            he(c)
                                ? 'אבגדהוש'[i]
                                : ['S', 'M', 'T', 'W', 'T', 'F', 'S'][i],
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
            color: navy,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t.autoRead),
            value: settings?['auto'] != false,
            onChanged: (v) => writeLocal(
              c,
              ref,
              (db) =>
                  putEntry(db, 'settings', 'reader', {...?settings, 'auto': v}),
            ),
          ),
          if (books.isEmpty) empty(t.noRead),
          for (final e in books.entries)
            Builder(
              builder: (_) {
                final r = e.value;
                final done = read.where((r) => r['book'] == e.key).toList();
                final count = r['total'] as int? ?? 0;
                final suffix = (r['ref'] as String)
                    .substring(e.key.length)
                    .trim();
                final folio = RegExp(r'^\d+[ab]$').hasMatch(suffix);
                final grid = folio || RegExp(r'^\d+$').hasMatch(suffix);
                String cellRef(int i) => folio
                    ? '${e.key} ${(i + 1) ~/ 2}${i.isOdd ? 'a' : 'b'}'
                    : '${e.key} $i';
                final coverage = {
                  for (final row in rows)
                    if (row['book'] == e.key &&
                        (row['kind'] == 'read' || row['kind'] == 'coverage'))
                      row['ref'] as String: sectionCoverage(
                        rows,
                        row['ref'] as String,
                      ),
                };
                final equivalent = coverage.values.fold(0.0, (a, b) => a + b);
                final recent = done.where((r) => dayOf(r) > today - 7).length;
                final percent = count == 0
                    ? 0
                    : (100 * equivalent / count).round();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: panel(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        section(
                          he(c) && r['heBook'] != '' ? '${r['heBook']}' : e.key,
                          count > 0
                              ? '${done.length}/$count'
                              : '${done.length} ${t.chapters}',
                          () => jump(c, book: e.key),
                        ),
                        LinearProgressIndicator(
                          value: count == 0
                              ? 0
                              : (equivalent / count).clamp(0, 1),
                        ),
                        if (count > 0) Text('$percent%'),
                        if (grid && count > 0 && count <= 200)
                          Wrap(
                            spacing: 3,
                            runSpacing: 3,
                            children: [
                              for (var i = 1; i <= count; i++)
                                Tooltip(
                                  message:
                                      '${cellRef(i)} · ${((coverage[cellRef(i)] ?? 0) * 100).round()}%',
                                  child: InkWell(
                                    key: ValueKey('chapter-cell-${cellRef(i)}'),
                                    onTap: () => openText(c, cellRef(i)),
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: tone(c, line),
                                        borderRadius: BorderRadius.circular(3),
                                        border: r['ref'] == cellRef(i)
                                            ? Border.all(color: tone(c, amber))
                                            : null,
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: Align(
                                        alignment: Alignment.bottomCenter,
                                        child: FractionallySizedBox(
                                          widthFactor: 1,
                                          heightFactor:
                                              coverage[cellRef(i)] ?? 0,
                                          child: ColoredBox(
                                            color: actionColor(c),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        if (recent > 0 && count > done.length)
                          Text(
                            '${t.finishIn}: ${((count - done.length) * 7 / recent).ceil()}',
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          if (plan == null)
            OutlinedButton.icon(
              onPressed: () => writeLocal(
                c,
                ref,
                (db) => putEntry(db, 'plan', 'tanakh', {'day': today}),
              ),
              icon: const Icon(Icons.add),
              label: Text(t.startPlan),
            )
          else
            panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  section(t.plan),
                  Text(
                    '${t.planDayLabel} ${(today - (plan['day'] as int) + 1).clamp(1, 365)} / 365',
                  ),
                  for (final s in planDay(today - (plan['day'] as int)))
                    Builder(
                      builder: (_) {
                        final book = s.substring(0, s.lastIndexOf(' '));
                        final b = bookNames
                            .where((b) => b.title == book)
                            .firstOrNull;
                        return ListTile(
                          title: Text(
                            he(c) && b != null
                                ? '${b.hebrew} ${number(c, int.parse(s.split(' ').last))}'
                                : s,
                          ),
                          leading: Icon(
                            read.any((r) => r['ref'] == s)
                                ? Icons.check_circle
                                : Icons.menu_book,
                          ),
                          onTap: () => openText(c, s),
                        );
                      },
                    ),
                  TextButton(
                    onPressed: () => writeLocal(c, ref, (db) async {
                      await journal.record('plan/tanakh').delete(db);
                    }),
                    child: Text(t.endPlan),
                  ),
                ],
              ),
            ),
        ],
      );
    }, () => ref.invalidate(entries));
  }
}
