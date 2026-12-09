part of 'main.dart';

String useQuery(TextEditingController controller) {
  final raw = useListenable(controller).text.trim();
  final query = useState(raw);
  useEffect(() {
    final timer = Timer(
      const Duration(milliseconds: 330),
      () => query.value = raw,
    );
    return timer.cancel;
  }, [raw]);
  return query.value;
}

typedef _JumpTarget = ({String reference, int? index});

final _titleMarks = RegExp(r'''[\u0591-\u05bd\u05bf-\u05c7'"׳״‘’“”]''');
final _titleSpaces = RegExp(r'[\s־-]+');

String _normalizeTitle(String value) => value
    .toLowerCase()
    .replaceAll(_titleMarks, '')
    .replaceAll(_titleSpaces, ' ')
    .trim();

Future<void> jump(BuildContext c, {String book = 'Genesis'}) async {
  final target = await sheet<_JumpTarget>(c, _Jump(book: book));
  if (target != null && c.mounted) {
    openText(c, target.reference, index: target.index);
  }
}

class _Jump extends HookConsumerWidget {
  const _Jump({required this.book});
  final String book;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t;
    final selected = useState(book);
    final choosing = useState(false);
    final picked = useState<String?>(null);
    final category = useState('');
    final input = useTextEditingController();
    final q = useListenable(input).text.trim();
    final books = ref.watch(catalog);
    final catalogTitles = useMemoized(
      () => [
        for (final book in books.value ?? const <Book>[])
          (
            book: book,
            english: _normalizeTitle(book.title),
            hebrew: _normalizeTitle(book.hebrew),
          ),
      ],
      [books.value],
    );
    final matches = useMemoized(() {
      final query = _normalizeTitle(q);
      final exact = <Book>[], startsWith = <Book>[], contains = <Book>[];
      for (final item in catalogTitles) {
        if (category.value.isNotEmpty && item.book.category != category.value) {
          continue;
        }
        if (query.isEmpty || item.english == query || item.hebrew == query) {
          exact.add(item.book);
        } else if (item.english.startsWith(query) ||
            item.hebrew.startsWith(query)) {
          startsWith.add(item.book);
        } else if (item.english.contains(query) ||
            item.hebrew.contains(query)) {
          contains.add(item.book);
        }
      }
      return [...exact, ...startsWith, ...contains];
    }, [catalogTitles, q, category.value]);
    final history = ref.watch(entries).value ?? [];
    final read = byKind(history, 'read').map((e) => e['ref']).toSet();
    final recent = byKind(history, 'visit');
    final b = books.value?.where((b) => b.title == selected.value).firstOrNull;
    final shape = bookShape(selected.value);
    void submit(String reference, {int? index}) {
      Navigator.pop<_JumpTarget>(c, (reference: reference, index: index));
    }

    void chooseBook(Book book) {
      FocusScope.of(c).unfocus();
      selected.value = book.title;
      input.clear();
      picked.value = null;
      choosing.value = false;
    }

    return Column(
      children: [
        sheetHeading(c, t.jump),
        Padding(
          padding: inset,
          child: TextField(
            controller: input,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: t.chapterRef,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.arrow_forward),
                tooltip: t.openLabel,
                onPressed: q.isEmpty ? null : () => submit(q),
              ),
            ),
            onChanged: (_) => choosing.value = true,
            onSubmitted: (_) {
              if (q.isNotEmpty) submit(q);
            },
          ),
        ),
        if (choosing.value && books.hasValue)
          Builder(
            builder: (_) {
              final options = {
                for (final b in books.value!) b.category: b.heCategory,
              };
              final keys = options.keys.toList();
              return choices(
                [t.allItems, ...(he(c) ? options.values : keys)],
                keys.indexOf(category.value) + 1,
                (i) => category.value = i == 0 ? '' : keys[i - 1],
              );
            },
          ),
        Expanded(
          child: choosing.value
              ? asyncBody(books, (_) {
                  if (matches.isEmpty) return empty(t.noTitles);
                  return ListView.builder(
                    itemCount: matches.length,
                    itemBuilder: (_, i) => ListTile(
                      title: Text(he(c) ? matches[i].hebrew : matches[i].title),
                      subtitle: Text(
                        he(c) ? matches[i].heCategory : matches[i].category,
                      ),
                      onTap: () => chooseBook(matches[i]),
                    ),
                  );
                }, () => ref.invalidate(catalog))
              : ListView(
                  padding: inset,
                  children: [
                    if (recent.isNotEmpty) ...[
                      Text(t.recent),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final v in recent.take(3))
                            ActionChip(
                              label: Text(recordTitle(c, v)),
                              onPressed: () => submit(
                                v['ref'] as String,
                                index: v['index'] as int?,
                              ),
                            ),
                        ],
                      ),
                    ],
                    section(
                      he(c) ? b?.hebrew ?? selected.value : selected.value,
                      t.chooseBook,
                      () => choosing.value = true,
                    ),
                    Text(t.chooseChapter),
                    Text(
                      '${t.readLabel} ■   ·   ${t.stopped} ◇',
                      style: TextStyle(color: tone(c, amber)),
                    ),
                    asyncBody(
                      ref.watch(shape),
                      (nodes) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final n in nodes.whereType<Map>()) ...[
                            if (nodes.length > 1)
                              Text(
                                he(c) ? n['heTitle'] : n['title'],
                                style: serif,
                              ),
                            Wrap(
                              spacing: 5,
                              runSpacing: 5,
                              children: [
                                for (final (i, count)
                                    in (n['chapters'] is List
                                            ? n['chapters'] as List
                                            : [1])
                                        .indexed)
                                  if (count != 0)
                                    Builder(
                                      builder: (c) {
                                        final talmud = n['talmud'] == true;
                                        final id = talmud
                                            ? '${1 + i ~/ 2}${i.isEven ? 'a' : 'b'}'
                                            : '${i + 1}';
                                        final target = n['chapters'] is List
                                            ? "${n['title']} $id"
                                            : n['title'] as String;
                                        final active = picked.value == target;
                                        final last =
                                            recent.firstOrNull?['ref'] ==
                                            target;
                                        return SizedBox(
                                          width: 44,
                                          height: 42,
                                          child: OutlinedButton(
                                            style: OutlinedButton.styleFrom(
                                              padding: EdgeInsets.zero,
                                              backgroundColor: active
                                                  ? actionColor(c)
                                                  : read.contains(target)
                                                  ? tone(
                                                      c,
                                                      const Color(0xffdce3ec),
                                                    )
                                                  : tone(c, paper),
                                              foregroundColor: active
                                                  ? Colors.white
                                                  : tone(c, ink),
                                              side: BorderSide(
                                                color: tone(
                                                  c,
                                                  last ? amber : line,
                                                ),
                                                width: last ? 2 : 1,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(9),
                                              ),
                                            ),
                                            onPressed: () =>
                                                picked.value = target,
                                            child: Text(
                                              talmud
                                                  ? he(c)
                                                        ? '${number(c, 1 + i ~/ 2)}${i.isEven ? '·' : ':'}'
                                                        : id
                                                  : number(c, i + 1),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                              ],
                            ),
                          ],
                        ],
                      ),
                      () => ref.invalidate(shape),
                    ),
                  ],
                ),
        ),
        Padding(
          padding: inset,
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => submit(picked.value ?? selected.value),
              child: Text(
                '${t.openLabel} · ${he(c) ? b?.hebrew ?? selected.value : selected.value} ${picked.value?.split(' ').last ?? ''}',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Topics extends HookConsumerWidget {
  const _Topics();
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final input = useTextEditingController();
    final q = useQuery(input);
    return Column(
      children: [
        Padding(
          padding: inset,
          child: TextField(
            controller: input,
            decoration: InputDecoration(
              hintText: c.t.topics,
              prefixIcon: const Icon(Icons.search),
            ),
          ),
        ),
        Expanded(
          child: q.isNotEmpty
              ? ListView(children: [_TopicMatches(q: q)])
              : asyncBody(
                  ref.watch(topicDirectory),
                  (items) => ListView.builder(
                    padding: inset,
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final item = items[i];
                      return Card(
                        child: ListTile(
                          title: Text(
                            bilingual(item['primaryTitle'] ?? item, he(c)),
                            style: serif,
                          ),
                          subtitle: Text(
                            bilingual(item['categoryDescription'], he(c)),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(Icons.arrow_forward),
                          onTap: () => push(c, _Topic(slug: item['slug'])),
                        ),
                      );
                    },
                  ),
                  () => ref.invalidate(topicDirectory),
                ),
        ),
      ],
    );
  }
}

class _TopicMatches extends ConsumerWidget {
  const _TopicMatches({required this.q});
  final String q;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final p = names(q);
    return asyncBody(ref.watch(p), (data) {
      final items = (data['completion_objects'] as List? ?? [])
          .where((v) => v['type'] == 'Topic')
          .toList();
      return items.isEmpty
          ? empty(c.t.noResults)
          : Column(
              children: [
                for (final v in items)
                  ListTile(
                    title: Text(v['title']),
                    onTap: () => push(c, _Topic(slug: v['key'])),
                  ),
              ],
            );
    }, () => ref.invalidate(p));
  }
}

class _Topic extends HookConsumerWidget {
  const _Topic({required this.slug});
  final String slug;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t;
    final tab = useState(0);
    final cat = useState('');
    final limit = useState(12);
    final p = topicDetails(slug);
    final snapshot = ref.watch(p);
    final stored =
        ref.watch(entries).value?.any((r) => r['id'] == 'topic/$slug') ?? false;
    final books = ref.watch(catalog).value ?? [];
    final cats = useMemoized(() => {for (final b in books) b.title: b}, [
      books,
    ]);
    return Scaffold(
      bottomNavigationBar: _navigation(c, 1, (i) {
        ref.read(_destination.notifier).select(i);
        Navigator.popUntil(c, (r) => r.isFirst);
      }),
      appBar: AppBar(
        title: Text(t.topics),
        actions: [
          IconButton(
            tooltip: stored ? t.isSaved : t.save,
            icon: Icon(stored ? Icons.bookmark : Icons.bookmark_border),
            onPressed: snapshot.value == null
                ? null
                : () => writeLocal(c, ref, (db) async {
                    if (stored) {
                      await journal.record('topic/$slug').delete(db);
                    } else {
                      await putEntry(db, 'topic', slug, {
                        'slug': slug,
                        'ref': bilingual(
                          snapshot.value!['primaryTitle'],
                          false,
                        ),
                        'he': bilingual(snapshot.value!['primaryTitle'], true),
                      });
                    }
                  }),
          ),
        ],
      ),
      body: shell(
        asyncBody(snapshot, (data) {
          final seen = <String>{};
          final refs = (data['refs'] as List? ?? [])
              .whereType<Map>()
              .where((r) => seen.add(_topicSourceRef(r)))
              .toList();
          final links = data['links'] as Map? ?? {};
          final parents =
              (links['displays-under']?['links'] as List? ?? const [])
                  .whereType<Map>()
                  .toList();
          final relatives = <String, Map>{}, children = <String, Map>{};
          for (final group in links.entries) {
            for (final l in group.value['links'] as List) {
              if (l['shouldDisplay'] == false) continue;
              relatives[l['topic']] = l;
              if (group.key == 'is-category-of' ||
                  group.key == 'displays-above') {
                children[l['topic']] = l;
              }
            }
          }
          String category(Map r) {
            final title = (r['ref'] as String).replaceFirst(
              RegExp(r' \d.*$'),
              '',
            );
            final b = cats[title];
            return b == null
                ? ''
                : he(c)
                ? b.heCategory
                : b.category;
          }

          final all = refs
              .where((r) => (r['is_sheet'] == true) == (tab.value == 2))
              .toList();
          final categories = all
              .map(category)
              .where((x) => x.isNotEmpty)
              .toSet()
              .toList();
          final filtered = all
              .where((r) => cat.value.isEmpty || category(r) == cat.value)
              .toList();
          return ListView.builder(
            padding: inset,
            itemCount:
                1 +
                (tab.value == 1
                    ? children.length
                    : math.min<int>(limit.value, filtered.length)) +
                1,
            itemBuilder: (_, i) {
              if (i == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () {
                            ref.read(_destination.notifier).select(1);
                            Navigator.popUntil(c, (route) => route.isFirst);
                          },
                          child: Text(t.topics),
                        ),
                        if (parents.isNotEmpty) ...[
                          const Icon(Icons.navigate_next, size: 16),
                          TextButton(
                            onPressed: () =>
                                push(c, _Topic(slug: parents.first['topic'])),
                            child: Text(
                              bilingual(
                                parents.first['title'] ??
                                    parents.first['topic'],
                                he(c),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      bilingual(data['primaryTitle'], he(c)),
                      style: serif.copyWith(fontSize: 36),
                    ),
                    Text(
                      bilingual(
                        data['description'] ?? data['categoryDescription'],
                        he(c),
                      ),
                    ),
                    const SizedBox(height: 12),
                    textTabs([t.sources, t.subtopics, t.sheets], tab.value, (
                      v,
                    ) {
                      tab.value = v;
                      cat.value = '';
                      limit.value = 12;
                    }),
                    if (tab.value == 0)
                      choices(
                        [t.allItems, ...categories],
                        categories.indexOf(cat.value) + 1,
                        (v) => cat.value = v == 0 ? '' : categories[v - 1],
                      ),
                    const Divider(),
                  ],
                );
              }
              if (i ==
                  (tab.value == 1
                          ? children.length
                          : math.min<int>(limit.value, filtered.length)) +
                      1) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (i == 1) empty(t.noResults),
                    if (tab.value != 1 && filtered.length > limit.value)
                      TextButton(
                        onPressed: () => limit.value += 12,
                        child: Text(t.more),
                      ),
                    Text(t.relatedTopics),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final l in relatives.values)
                          ActionChip(
                            label: Text(
                              bilingual(l['title'] ?? l['topic'], he(c)),
                            ),
                            onPressed: () => push(c, _Topic(slug: l['topic'])),
                          ),
                      ],
                    ),
                  ],
                );
              }
              if (tab.value == 1) {
                final l = children.values.elementAt(i - 1);
                return ListTile(
                  title: Text(bilingual(l['title'] ?? l['topic'], he(c))),
                  onTap: () => push(c, _Topic(slug: l['topic'])),
                );
              }
              final r = filtered[i - 1];
              final id = (r['ref'] as String).split(' ').last;
              if (tab.value == 2) return _SheetTile(id: id);
              return _SourceTile(
                reference: _topicSourceRef(r),
                category: category(r),
              );
            },
          );
        }, () => ref.invalidate(p)),
      ),
    );
  }
}

String _topicSourceRef(Map row) =>
    ((row['expandedRefs'] as List?)?.firstOrNull ?? row['ref']) as String;

class _SourceTile extends ConsumerWidget {
  const _SourceTile({required this.reference, this.category = ''});
  final String reference, category;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final snapshot = ref.watch(previewText(reference));
    final d = snapshot.value;
    return Card(
      child: ListTile(
        title: Text(
          he(c) ? (d?['heRef'] ?? reference) : reference,
          style: TextStyle(color: tone(c, navy), fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          d == null ? category : clean(d[he(c) ? 'he' : 'text']),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: sourceStyle(
            d == null ? category : clean(d[he(c) ? 'he' : 'text']),
          ).copyWith(fontSize: 17),
        ),
        onTap: () => openText(c, reference),
      ),
    );
  }
}

class _SheetTile extends ConsumerWidget {
  const _SheetTile({required this.id});
  final String id;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final d = ref.watch(sheetDetails(id)).value;
    return ListTile(
      title: Text(d == null ? '${c.t.sheets} $id' : clean(d['title'])),
      onTap: () => push(c, _Sheet(id: id)),
    );
  }
}

class _Sheet extends ConsumerWidget {
  const _Sheet({required this.id});
  final String id;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final p = sheetDetails(id);
    return Scaffold(
      appBar: AppBar(title: Text(c.t.sheets)),
      body: shell(
        asyncBody(ref.watch(p), (d) {
          Iterable<Map> flatten(List sources) sync* {
            for (final s in sources.whereType<Map>()) {
              yield s;
              if (s['subsources'] is List) yield* flatten(s['subsources']);
            }
          }

          final rows = flatten(d['sources'] ?? []).toList();
          return ListView.builder(
            padding: inset,
            itemCount: rows.length + 1,
            itemBuilder: (_, i) {
              if (i == 0) return Text(clean(d['title']), style: serif);
              final s = rows[i - 1];
              return ListTile(
                title: Text(
                  bilingual(
                    s['text'] ??
                        s['outsideBiText'] ??
                        s['outsideText'] ??
                        s['comment'],
                    he(c),
                  ),
                ),
                subtitle: s['ref'] == null
                    ? null
                    : Text(he(c) ? s['heRef'] ?? s['ref'] : s['ref']),
                onTap: s['ref'] == null ? null : () => openText(c, s['ref']),
              );
            },
          );
        }, () => ref.invalidate(p)),
      ),
    );
  }
}

class _Search extends HookConsumerWidget {
  const _Search({required this.booksFirst, required this.cancel});
  final bool booksFirst;
  final VoidCallback cancel;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t;
    final input = useTextEditingController();
    final q = useQuery(input);
    final focus = useFocusNode();
    final focused = useListenable(focus).hasFocus;
    final tab = useState(booksFirst ? 1 : 0);
    final period = useState('');
    final mode = useState(0);
    final bookPage = useState(0);
    final filters = useState(<String>{});
    final exact = useState(false);
    final order = useState(false);
    final page = useState(0);
    final books = ref.watch(catalog).value ?? [];
    final categories = useMemoized(
      () => {for (final b in books) b.category: b.heCategory},
      [books],
    );
    final paths = useMemoized(() {
      if (tab.value == 4) return '';
      if (tab.value != 2) return filters.value.join('|');
      return books
          .where(
            (b) =>
                b.isCommentary &&
                (filters.value.isEmpty || filters.value.contains(b.category)),
          )
          .map((b) => b.searchPath.split('/').first)
          .toSet()
          .join('|');
    }, [books, tab.value, filters.value]);
    useEffect(() {
      page.value = 0;
      bookPage.value = 0;
      return null;
    }, [q, paths, tab.value, exact.value, order.value]);
    final inBooks = tab.value == 1;
    final suggestions = inBooks && focused && q.isNotEmpty;
    return ListView(
      padding: inset,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: TextField(
                controller: input,
                focusNode: focus,
                autofocus: booksFirst,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => focus.unfocus(),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: inBooks ? t.bookTitle : t.librarySearch,
                  suffixIcon: IconButton(
                    tooltip: t.clear,
                    onPressed: input.clear,
                    icon: const Icon(Icons.clear),
                  ),
                ),
              ),
            ),
            TextButton(onPressed: cancel, child: Text(t.cancel)),
          ],
        ),
        const SizedBox(height: 10),
        if (!suggestions)
          _SearchTabs(
            [t.texts, t.books, t.commentaries, t.topics, t.sheets],
            tab.value,
            (v) {
              focus.unfocus();
              tab.value = v;
            },
          ),
        if (inBooks)
          _BookLookup(
            term: q,
            mode: mode.value,
            onMode: (v) => mode.value = v,
            period: period.value,
            onPeriod: (v) => period.value = v,
            suggestions: suggestions,
            page: bookPage.value,
            onPage: (v) => bookPage.value = v,
            showAll: focus.unfocus,
            searchTexts: () {
              focus.unfocus();
              tab.value = 0;
            },
          )
        else if (q.isEmpty)
          empty(t.librarySearch)
        else if (tab.value == 3)
          _TopicMatches(q: q)
        else ...[
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (tab.value != 4)
                TextButton.icon(
                  icon: const Icon(Icons.tune),
                  label: Text('${t.filter} · ${filters.value.length}'),
                  onPressed: () => showDialog(
                    context: c,
                    builder: (ctx) => HookBuilder(
                      builder: (ctx) {
                        final selected = useState({...filters.value});
                        return AlertDialog(
                          title: Text(t.filter),
                          content: SingleChildScrollView(
                            child: Wrap(
                              spacing: 5,
                              children: [
                                for (final k in categories.keys)
                                  FilterChip(
                                    label: Text(he(c) ? categories[k]! : k),
                                    selected: selected.value.contains(k),
                                    onSelected: (on) => selected.value = on
                                        ? {...selected.value, k}
                                        : ({...selected.value}..remove(k)),
                                  ),
                              ],
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(t.cancel),
                            ),
                            FilledButton(
                              onPressed: () {
                                filters.value = selected.value;
                                Navigator.pop(ctx);
                              },
                              child: Text(t.choose),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              TextButton.icon(
                onPressed: () => order.value = !order.value,
                icon: const Icon(Icons.sort),
                label: Text(order.value ? t.chronological : t.relevance),
              ),
              if (tab.value != 4)
                FilterChip(
                  label: Text(t.forms),
                  selected: !exact.value,
                  onSelected: (v) => exact.value = !v,
                ),
            ],
          ),
          if (tab.value != 4)
            Wrap(
              spacing: 5,
              children: [
                for (final k in filters.value)
                  InputChip(
                    label: Text(he(c) ? categories[k] ?? k : k),
                    onDeleted: () =>
                        filters.value = {...filters.value}..remove(k),
                  ),
              ],
            ),
          if (tab.value == 0) _DirectSource(q: q),
          if (tab.value != 2 || paths.isNotEmpty)
            _Hits(
              query: (
                term: q,
                type: tab.value == 4 ? 'sheet' : 'text',
                paths: paths,
                exact: exact.value,
                chronological: order.value,
                page: page.value,
                lang: '',
              ),
              onPage: (i) => page.value = i,
            )
          else
            empty(t.noResults),
        ],
      ],
    );
  }
}

class _DirectSource extends ConsumerWidget {
  const _DirectSource({required this.q});
  final String q;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final name = ref.watch(names(q)).value;
    final key = (
      term: q,
      type: 'text',
      paths: 'Tanakh',
      exact: true,
      chronological: true,
      page: 0,
      lang: '',
    );
    final hits = ref.watch(searchHits(key)).value;
    final source = hits?.firstOrNull?['_source'];
    final target = name?['is_ref'] == true ? name!['ref'] : source?['ref'];
    if (target == null) return const SizedBox.shrink();
    return Card(
      color: tone(c, const Color(0xffefe7d5)),
      child: ListTile(
        leading: Icon(Icons.menu_book, color: tone(c, amber)),
        title: Text(c.t.phrase),
        subtitle: Text(
          name?['is_ref'] == true
              ? q
              : he(c)
              ? source['heRef']
              : target,
        ),
        onTap: () => openText(c, target),
      ),
    );
  }
}

class _Hits extends ConsumerWidget {
  const _Hits({required this.query, required this.onPage, this.onPick});
  final SearchQuery query;
  final ValueChanged<int> onPage;
  final ValueChanged<String>? onPick;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final p = searchHits(query);
    return asyncBody(ref.watch(p), (rows) {
      final seen = <String>{};
      return Column(
        children: [
          if (rows.isEmpty) empty(c.t.noResults),
          for (final hit in rows)
            if (seen.add('${hit['_source']['ref'] ?? hit['_id']}'))
              Builder(
                builder: (_) {
                  final source = hit['_source'];
                  final sheet = source['sheetId'] != null;
                  final title = sheet
                      ? clean(source['title'])
                      : he(c)
                      ? source['heRef'] ?? source['ref']
                      : source['ref'];
                  final fragments = (hit['highlight'] as Map?)?.values
                      .whereType<List>()
                      .firstOrNull;
                  final snippet = fragments?.firstOrNull as String? ?? '';
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      title,
                      style: TextStyle(
                        color: tone(c, navy),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: RichText(
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      text: TextSpan(
                        style: sourceStyle(clean(snippet))
                            .copyWith(fontSize: 18, color: tone(c, ink)),
                        children: [
                          for (final match in RegExp(
                            r'<b>(.*?)</b>|([^<]+)',
                            dotAll: true,
                          ).allMatches(snippet))
                            TextSpan(
                              text: match[1] ?? match[2],
                              style: match[1] == null
                                  ? null
                                  : TextStyle(
                                      backgroundColor: tone(
                                        c,
                                        const Color(0xfff4dd98),
                                      ),
                                    ),
                            ),
                        ],
                      ),
                    ),
                    onTap: () {
                      if (sheet) {
                        push(c, _Sheet(id: '${source['sheetId']}'));
                      } else if (onPick != null) {
                        onPick!(source['ref']);
                      } else {
                        openText(c, source['ref']);
                      }
                    },
                  );
                },
              ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (query.page > 0)
                TextButton(
                  onPressed: () => onPage(query.page - 1),
                  child: Text(c.t.previous),
                ),
              if (rows.length == 30)
                TextButton(
                  onPressed: () => onPage(query.page + 1),
                  child: Text(c.t.more),
                ),
            ],
          ),
        ],
      );
    }, () => ref.invalidate(p));
  }
}
