part of 'main.dart';

const _noteFills = [
  Color(0xffe2b044),
  Color(0xff7d9bc1),
  Color(0xff8fae8b),
  Color(0xffd49a9a),
];
const _noteTints = [
  Color(0xfff6ecd8),
  Color(0xffe3e8ee),
  Color(0xffe5ede3),
  Color(0xfff4e4e2),
];
List<String> _colorNames(Translations t) => [t.gold, t.blue, t.green, t.pink];
int _noteColor(Json row) => (row['color'] as int? ?? 0).clamp(0, 3);
String _annotationLabel(BuildContext c, Json row) => row['commentary'] is Map
    ? '${row[he(c) ? 'label' : 'source']}'
    : he(c)
    ? '${row['label']}'.replaceFirst(
        RegExp(r':\d+$'),
        ':${number(c, (row['index'] as int? ?? 0) + 1)}',
      )
    : '${row['source']}';
List<Json> _annotations(List<Json> rows) => rows
    .where(
      (r) =>
          r['kind'] == 'annotation' ||
          r['kind'] == 'mark' && '${r['note'] ?? ''}'.isNotEmpty,
    )
    .toList();

Future<String?> _newCollection(BuildContext c) => showDialog<String>(
  context: c,
  builder: (ctx) => HookBuilder(
    builder: (_) {
      final input = useTextEditingController();
      return AlertDialog(
        title: Text(c.t.newCollection),
        content: TextField(
          controller: input,
          autofocus: true,
          decoration: InputDecoration(labelText: c.t.collection),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(c.t.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, input.text.trim()),
            child: Text(c.t.save),
          ),
        ],
      );
    },
  ),
);

Future<void> editAnnotation(
  BuildContext c,
  WidgetRef ref,
  Passage p,
  int index, {
  required String text,
  required int start,
  required int end,
  required bool english,
  Json? old,
  Commentary? commentary,
}) async {
  final rows = ref.read(entries).value ?? [];
  final result = await sheet<({String note, String group, int color})>(
    c,
    HookBuilder(
      builder: (ctx) {
        final note = useTextEditingController(text: old?['note'] as String?);
        final color = useState(old == null ? 0 : _noteColor(old));
        final group = useState(old?['group'] as String? ?? '');
        final groups = useState(
          byKind(rows, 'group').map((r) => '${r['name']}').toSet().toList(),
        );
        final t = ctx.t;
        return Column(
          children: [
            sheetHeading(ctx, old == null ? t.newNote : t.edit),
            Expanded(
              child: ListView(
                padding: inset,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: tone(ctx, _noteTints[color.value]),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          commentary != null
                              ? (he(ctx)
                                    ? commentary.heTitle
                                    : commentary.title)
                              : he(ctx)
                              ? '${p.heReference}:${number(ctx, index + 1)}'
                              : p.segmentRef(index),
                          style: TextStyle(
                            color: tone(ctx, navy),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          text,
                          maxLines: commentary == null ? null : 4,
                          overflow: commentary == null
                              ? null
                              : TextOverflow.ellipsis,
                          style: sourceStyle(text)
                              .copyWith(fontSize: 19, height: 1.5),
                          textDirection: english
                              ? TextDirection.ltr
                              : TextDirection.rtl,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    t.yourNote,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    key: const ValueKey('note-input'),
                    controller: note,
                    minLines: 4,
                    maxLines: 8,
                    decoration: InputDecoration(hintText: t.yourNote),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(t.highlightColor),
                      for (var i = 0; i < _noteFills.length; i++)
                        Semantics(
                          selected: color.value == i,
                          button: true,
                          label: _colorNames(t)[i],
                          child: InkWell(
                            onTap: () => color.value = i,
                            borderRadius: BorderRadius.circular(24),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _noteFills[i],
                                border: Border.all(
                                  color: tone(
                                    ctx,
                                    color.value == i ? ink : line,
                                  ),
                                  width: 3,
                                ),
                              ),
                              child: color.value == i
                                  ? const Icon(
                                      Icons.check,
                                      color: ink,
                                      size: 20,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    t.collection,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final g in groups.value)
                        FilterChip(
                          label: Text(g),
                          labelStyle: TextStyle(
                            color: group.value == g
                                ? Colors.white
                                : tone(ctx, ink),
                          ),
                          selected: group.value == g,
                          onSelected: (on) => group.value = on ? g : '',
                        ),
                      IconButton(
                        tooltip: t.newCollection,
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () async {
                          final name = await _newCollection(ctx);
                          if (name != null && name.isNotEmpty && ctx.mounted) {
                            groups.value = {...groups.value, name}.toList();
                            group.value = name;
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(t.local, style: Theme.of(ctx).textTheme.bodySmall),
                ],
              ),
            ),
            Padding(
              padding: inset,
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 52),
                      ),
                      onPressed: () => Navigator.pop(ctx, (
                        note: note.text.trim(),
                        group: group.value,
                        color: color.value,
                      )),
                      child: Text(t.saveNote),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(t.cancel),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
  if (result == null || !c.mounted) return;
  await writeLocal(
    c,
    ref,
    (db) => saveAnnotation(
      db,
      p,
      index,
      id: old?['id'] as String?,
      text: text,
      note: result.note,
      group: result.group,
      color: result.color,
      start: start,
      end: end,
      english: english,
      commentary: commentary,
    ),
  );
}

Future<void> _exportNotes(BuildContext c, List<Json> notes) async {
  final text = notes
      .map(
        (r) => [
          _annotationLabel(c, r),
          '> ${r['excerpt']}',
          '${r['note'] ?? ''}',
          if ('${r['group'] ?? ''}'.isNotEmpty)
            '${c.t.collection}: ${r['group']}',
        ].join('\n\n'),
      )
      .join('\n\n---\n\n');
  try {
    final bytes = utf8.encode(text);
    final file = XFile.fromData(
      bytes,
      mimeType: 'text/plain',
      name: 'sefaria-notes.txt',
    );
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      final box = c.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: ['sefaria-notes.txt'],
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
      return;
    }
    final location = await getSaveLocation(suggestedName: 'sefaria-notes.txt');
    if (location != null) await file.saveTo(location.path);
  } catch (_) {
    if (c.mounted) {
      ScaffoldMessenger.of(c)
          .showSnackBar(SnackBar(content: Text(c.t.saveError)));
    }
  }
}

class NotesPage extends StatelessWidget {
  const NotesPage({super.key, this.book});
  final String? book;
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: Text(c.t.myNotes)),
    body: shell(NotesList(book: book)),
  );
}

class NotesList extends HookConsumerWidget {
  const NotesList({super.key, this.book});
  final String? book;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final query = useTextEditingController();
    final needle = useListenable(query).text.toLowerCase().trim();
    final sort = useState(0);
    final color = useState(-1);
    final group = useState('');
    final t = c.t;
    return asyncBody(ref.watch(entries), (rows) {
      final all = _annotations(rows)
          .where((r) => book == null || r['book'] == book)
          .toList();
      final notes = all
          .where(
            (r) =>
                (color.value < 0 || _noteColor(r) == color.value) &&
                (group.value.isEmpty || r['group'] == group.value) &&
                [
                  'excerpt',
                  'note',
                  'label',
                  'source',
                  'group',
                  'book',
                  'heBook',
                ].any(
                  (key) => '${r[key] ?? ''}'.toLowerCase().contains(needle),
                ),
          )
          .toList();
      String heading(Json r) => sort.value == 0
          ? '${he(c) ? r['heBook'] ?? r['book'] : r['book']}'
          : sort.value == 1
          ? dateLabel(c, r)
          : '${r['group'] ?? ''}'.isEmpty
          ? t.noCollection
          : '${r['group']}';
      notes.sort((a, b) {
        if (sort.value == 1) {
          return (b['time'] as int).compareTo(a['time'] as int);
        }
        final groupOrder = heading(a).compareTo(heading(b));
        return groupOrder != 0
            ? groupOrder
            : (b['time'] as int).compareTo(a['time'] as int);
      });
      return ListView(
        padding: inset,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: query,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: '${t.find} · ${t.myNotes}',
                  ),
                ),
              ),
              IconButton(
                tooltip: t.exportNotes,
                onPressed: all.isEmpty ? null : () => _exportNotes(c, all),
                icon: const Icon(Icons.file_download_outlined),
              ),
            ],
          ),
          const SizedBox(height: 12),
          choices(
            [t.byBook, t.byDate, t.byCollection],
            sort.value,
            (v) => sort.value = v,
          ),
          Row(
            children: [
              Expanded(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: group.value,
                  items: [
                    DropdownMenuItem(value: '', child: Text(t.allItems)),
                    for (final g in {
                      ...all.map((r) => '${r['group'] ?? ''}'),
                      group.value,
                    }.where((s) => s.isNotEmpty).toSet())
                      DropdownMenuItem(value: g, child: Text(g)),
                  ],
                  onChanged: (v) => group.value = v ?? '',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: DropdownButton<int>(
                  isExpanded: true,
                  value: color.value,
                  items: [
                    DropdownMenuItem(value: -1, child: Text(t.allColors)),
                    for (var i = 0; i < 4; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text(_colorNames(t)[i]),
                      ),
                  ],
                  onChanged: (v) => color.value = v ?? -1,
                ),
              ),
            ],
          ),
          if (notes.isEmpty) empty(),
          for (var i = 0; i < notes.length; i++) ...[
            if (i == 0 || heading(notes[i]) != heading(notes[i - 1]))
              Padding(
                padding: const EdgeInsets.only(top: 18, bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        heading(notes[i]),
                        style: serif.copyWith(fontSize: 18),
                      ),
                    ),
                    Text(
                      '${notes.where((r) => heading(r) == heading(notes[i])).length} ${t.notes}',
                      style: TextStyle(
                        fontSize: 12,
                        color: tone(c, _homeMuted),
                      ),
                    ),
                  ],
                ),
              ),
            _NoteCard(row: notes[i]),
          ],
        ],
      );
    }, () => ref.invalidate(entries));
  }
}

class _NoteCard extends ConsumerWidget {
  const _NoteCard({required this.row});
  final Json row;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    Future<void> edit() async {
      if (row['kind'] != 'annotation') {
        final result = await _markForm(c, ref.read(entries).value ?? [], row);
        if (result != null && c.mounted) {
          await writeLocal(c, ref, (db) async {
            await journal.record(row['id'] as String).update(db, {
              'note': result.note,
              'group': result.group,
            });
          });
        }
        return;
      }
      try {
        final p = await ref.read(passage(row['ref'] as String).future);
        if (c.mounted) {
          await editAnnotation(
            c,
            ref,
            p,
            row['index'] as int,
            text: row['excerpt'] as String,
            start: row['start'] as int,
            end: row['end'] as int,
            english: row['english'] == true,
            old: row,
            commentary: annotationCommentary(row),
          );
        }
      } catch (_) {
        if (c.mounted) {
          ScaffoldMessenger.of(c)
              .showSnackBar(SnackBar(content: Text(c.t.loadError)));
        }
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () =>
            openText(c, row['ref'] as String, index: row['index'] as int?),
        borderRadius: BorderRadius.circular(16),
        child: panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _annotationLabel(c, row),
                      style: TextStyle(
                        color: tone(c, navy),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    [
                      dateLabel(c, row),
                      '${row['group'] ?? ''}',
                    ].where((s) => s.isNotEmpty).join(' · '),
                    style: TextStyle(fontSize: 12, color: tone(c, _homeMuted)),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (action) async {
                      if (action == 'edit') {
                        await edit();
                        return;
                      }
                      await writeLocal(c, ref, (db) async {
                        await journal.record(row['id'] as String).delete(db);
                      });
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'edit', child: Text(c.t.edit)),
                      PopupMenuItem(value: 'delete', child: Text(c.t.remove)),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tone(c, _noteTints[_noteColor(row)]),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${row['excerpt']}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: sourceStyle('${row['excerpt']}')
                      .copyWith(fontSize: 17),
                ),
              ),
              if ('${row['note'] ?? ''}'.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${row['note']}',
                    style: const TextStyle(fontSize: 14, height: 1.5),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
