part of 'main.dart';

class _SearchTabs extends StatelessWidget {
  const _SearchTabs(this.labels, this.active, this.select);
  final List<String> labels;
  final int active;
  final ValueChanged<int> select;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: tone(context, _progressTrack),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (final (i, label) in labels.indexed)
            Expanded(
              child: Semantics(
                selected: i == active,
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => select(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 9,
                      horizontal: 2,
                    ),
                    decoration: BoxDecoration(
                      color: i == active
                          ? tone(context, ivory)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: i == active
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

String _entityName(BuildContext c, Map entity) =>
    bilingual({'he': entity['title_he'], 'en': entity['title_en']}, he(c));
String _lookupTerm(String term) => term
    .replaceAll(RegExp('[\u0591-\u05bd\u05bf-\u05c7]'), '')
    .replaceAll('״', '"')
    .replaceAll('׳', "'");

Map<String, String> _periods(Translations t) => {
  'T': t.tannaim,
  'A': t.amoraim,
  'G': t.geonim,
  'RI': t.rishonim,
  'AH': t.acharonim,
  'CO': t.modernEra,
};

String _dateRange(Map author) {
  final range = [
    author['birthYear'],
    author['deathYear'],
  ].whereType<num>().join('–');
  return range.isEmpty ? '' : '\u2066$range\u2069';
}

class _BookResult {
  const _BookResult(
    this.title,
    this.hebrew,
    this.categories, {
    this.collection = '',
    this.author = '',
    this.era = '',
    this.variants = const [],
  });
  final String title, hebrew, collection, author, era;
  final List<String> categories, variants;

  factory _BookResult.catalog(Book book) =>
      _BookResult(book.title, book.hebrew, [book.category]);

  factory _BookResult.remote(Map row, {String author = '', String era = ''}) {
    final isCollection = row['isCategory'] == true;
    final title = row['title_en'] as String;
    final path = (row['path'] ?? row['url']) as String? ?? '';
    final collection = isCollection ? path.replaceFirst('/texts/', '') : '';
    final categories = (row['categories'] as List? ?? [])
        .whereType<String>()
        .toList();
    return _BookResult(
      title,
      row['title_he'] as String? ?? title,
      categories.isEmpty && collection.isNotEmpty
          ? [collection.split('/').first]
          : categories,
      collection: collection,
      author: author,
      era: row['era'] as String? ?? era,
      variants: (row['titleVariants'] as List? ?? [])
          .whereType<String>()
          .toList(),
    );
  }

  String get key => collection.isEmpty ? title : collection;
  bool titleMatches(String term) => [
    title,
    hebrew,
    ...variants,
  ].any((s) => _normalizeTitle(s).contains(term));
}

List<_BookResult> _authorWorks(Map data, String author, String era) {
  final works = [
    for (final row in (data['indexes'] as List? ?? []).whereType<Map>())
      if (row['title'] is Map && row['title']['en'] is String)
        _BookResult.remote(
          {
            ...row,
            'title_en': row['title']['en'],
            'title_he': row['title']['he'],
          },
          author: author,
          era: era,
        ),
  ];
  int priority(_BookResult b) {
    if (b.collection.isNotEmpty && b.categories.contains('Halakhah')) return 0;
    if (b.categories.contains('Jewish Thought')) return 1;
    return b.collection.isNotEmpty ? 2 : 3;
  }

  return [for (var i = 0; i < 4; i++) ...works.where((b) => priority(b) == i)];
}

class _BookLookup extends HookConsumerWidget {
  const _BookLookup({
    required this.term,
    required this.mode,
    required this.onMode,
    required this.period,
    required this.onPeriod,
    required this.suggestions,
    required this.page,
    required this.onPage,
    required this.showAll,
    required this.searchTexts,
  });
  final String term, period;
  final int mode, page;
  final bool suggestions;
  final ValueChanged<int> onMode, onPage;
  final ValueChanged<String> onPeriod;
  final VoidCallback showAll, searchTexts;

  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t;
    final query = _lookupTerm(term);
    final norm = _normalizeTitle(term);
    final authorsProvider = lookupAuthors(query);
    final booksProvider = lookupBooks((query, suggestions ? 0 : page));
    final authorsResult = norm.isNotEmpty && (suggestions || mode != 2)
        ? ref.watch(authorsProvider)
        : const AsyncData(<Map>[]);
    final booksResult = norm.isNotEmpty && (suggestions || mode != 1)
        ? ref.watch(booksProvider)
        : const AsyncData(<Map>[]);
    final authors = authorsResult.value ?? [];
    final eras = _periods(t);
    final authorsBySlug = {for (final a in authors) a['slug']: a};
    final visibleAuthors = authors
        .where((a) => suggestions || period.isEmpty || a['era'] == period)
        .toList();
    final local = ref.watch(catalog).value ?? const <Book>[];
    final (exact, partial) = useMemoized(() {
      final exact = <_BookResult>[];
      final partial = <_BookResult>[];
      for (final b in local) {
        final english = _normalizeTitle(b.title),
            hebrew = _normalizeTitle(b.hebrew);
        if (english == norm || hebrew == norm) {
          exact.add(_BookResult.catalog(b));
        } else if (norm.isEmpty ||
            english.contains(norm) ||
            hebrew.contains(norm)) {
          if (partial.length < 30) partial.add(_BookResult.catalog(b));
        }
      }
      return (exact, partial);
    }, [local, norm]);
    final authorWorks = <_BookResult>[];
    if (mode == 0 || suggestions) {
      for (final author in visibleAuthors.take(2)) {
        final matchesName =
            _normalizeTitle(_entityName(c, author)).contains(norm) ||
            [
              author['title_he'],
              author['title_en'],
              ...(author['titleVariants'] as List? ?? []),
            ].whereType<String>().any((s) => _normalizeTitle(s).contains(norm));
        if (matchesName && (page == 0 || suggestions)) {
          final data = ref.watch(authorProfile(author['slug'] as String)).value;
          if (data != null) {
            final works = _authorWorks(
              data,
              _entityName(c, author),
              author['era'] as String? ?? '',
            );
            authorWorks.addAll(
              works
                  .where(
                    (b) =>
                        b.collection.isNotEmpty ||
                        b.categories.contains('Jewish Thought'),
                  )
                  .take(4),
            );
            authorWorks.addAll(works.take(8));
          }
        }
      }
    }
    final remote = <_BookResult>[];
    for (final row in booksResult.value ?? const <Map>[]) {
      if (row['title_en'] is! String) continue;
      final slug = (row['authors'] as List?)?.firstOrNull;
      final author = authorsBySlug[slug];
      final names = (row['author_names'] as List? ?? []).whereType<String>();
      final display = author != null
          ? _entityName(c, author)
          : names
                    .where((s) => RegExp('[א-ת]').hasMatch(s) == he(c))
                    .firstOrNull ??
                names.firstOrNull ??
                '';
      final book = _BookResult.remote(row, author: display);
      if (mode != 2 || suggestions || book.titleMatches(norm)) remote.add(book);
    }
    final remoteByTitle = {for (final b in remote) b.title: b};
    final results = <String, _BookResult>{};
    for (final b in [
      if ((suggestions || page == 0) && (mode != 1 || suggestions))
        ...exact.map((b) => remoteByTitle[b.title] ?? b),
      ...authorWorks,
      ...remote,
      if ((suggestions || page == 0) && (mode != 1 || suggestions)) ...partial,
    ]) {
      if (!suggestions && period.isNotEmpty && b.era != period) continue;
      results.putIfAbsent(b.key, () => b);
    }
    final showAuthors = (mode != 2 || suggestions) && norm.isNotEmpty;
    final showBooks = mode != 1 || suggestions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!suggestions)
          Row(
            children: [
              Expanded(
                child: choices(
                  [t.allItems, t.byAuthor, t.byTitle],
                  mode,
                  onMode,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: t.periods,
                onSelected: onPeriod,
                itemBuilder: (_) => [
                  PopupMenuItem(value: '', child: Text(t.periods)),
                  for (final e in eras.entries)
                    PopupMenuItem(value: e.key, child: Text(e.value)),
                ],
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 6),
                  child: Row(
                    children: [
                      Text(
                        eras[period] ?? t.periods,
                        style: TextStyle(fontSize: 13, color: tone(c, navy)),
                      ),
                      Icon(Icons.arrow_drop_down, color: tone(c, navy)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        if (showAuthors && visibleAuthors.isNotEmpty) ...[
          _LookupHeading(suggestions ? t.author : t.authors),
          for (final author in visibleAuthors.take(
            suggestions ? 1 : visibleAuthors.length,
          ))
            _AuthorTile(author: author, query: term),
        ],
        if (showBooks && results.isNotEmpty) ...[
          _LookupHeading(
            t.books,
            action: suggestions ? t.showAll : null,
            onTap: showAll,
          ),
          for (final b in results.values.take(suggestions ? 3 : 42))
            _BookTile(book: b, query: term, leading: suggestions),
        ],
        if (suggestions) ...[
          _LookupHeading(t.searchTexts),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.search, color: tone(c, navy)),
            title: Text(t.searchForText(query: term)),
            onTap: searchTexts,
          ),
          if (visibleAuthors.firstOrNull case final author?)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.tag, color: tone(c, navy)),
              title: Text(t.authorTopic(name: _entityName(c, author))),
              onTap: () => push(c, _Topic(slug: author['slug'] as String)),
            ),
        ],
        if (authorsResult.isLoading || booksResult.isLoading)
          const LinearProgressIndicator(),
        if (authorsResult.hasError || booksResult.hasError)
          TextButton(
            onPressed: () {
              if (authorsResult.hasError) ref.invalidate(authorsProvider);
              if (booksResult.hasError) ref.invalidate(booksProvider);
            },
            child: Text(t.retry),
          ),
        if (!suggestions &&
            norm.isNotEmpty &&
            !authorsResult.isLoading &&
            !booksResult.isLoading &&
            !authorsResult.hasError &&
            !booksResult.hasError &&
            visibleAuthors.isEmpty &&
            results.isEmpty)
          empty(t.noResults),
        if (!suggestions &&
            showBooks &&
            (page > 0 || (booksResult.value?.length ?? 0) == 30))
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (page > 0)
                TextButton(
                  onPressed: () => onPage(page - 1),
                  child: Text(t.previous),
                ),
              if (booksResult.value?.length == 30)
                TextButton(
                  onPressed: () => onPage(page + 1),
                  child: Text(t.more),
                ),
            ],
          ),
      ],
    );
  }
}

class _LookupHeading extends StatelessWidget {
  const _LookupHeading(this.label, {this.action, this.onTap});
  final String label;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext c) => Row(
    children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: tone(c, _homeMuted),
            ),
          ),
        ),
      ),
      if (action != null) TextButton(onPressed: onTap, child: Text(action!)),
    ],
  );
}

class _AuthorTile extends StatelessWidget {
  const _AuthorTile({required this.author, required this.query});
  final Map author;
  final String query;
  @override
  Widget build(BuildContext c) {
    final name = _entityName(c, author);
    final details = [
      _periods(c.t)[author['era']],
      _dateRange(author),
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: tone(c, _coolTile),
            foregroundColor: tone(c, navy),
            child: Text(
              name.split(' ').first.characters.take(7).toString(),
              style: const TextStyle(
                fontFamily: 'Frank Ruhl Libre',
                fontSize: 12,
              ),
            ),
          ),
          title: _LookupHighlight(name, query, serif.copyWith(fontSize: 19)),
          subtitle: details.isEmpty ? null : Text(details),
          trailing: const Icon(Icons.navigate_next),
          onTap: () => push(
            c,
            _AuthorPage(slug: author['slug'] as String, initial: author),
          ),
        ),
      ),
    );
  }
}

class _LookupHighlight extends StatelessWidget {
  const _LookupHighlight(this.label, this.query, this.style);
  final String label, query;
  final TextStyle style;
  @override
  Widget build(BuildContext c) {
    final term = _normalizeTitle(query);
    if (term.isEmpty) return Text(label, style: style);
    final match = _matches(
      label.replaceAll('"', '״'),
      query.replaceAll('"', '״'),
      0,
      false,
    ).firstOrNull;
    if (match == null) return Text(label, style: style);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: label.substring(0, match.start)),
          TextSpan(
            text: label.substring(match.start, match.end),
            style: TextStyle(backgroundColor: tone(c, const Color(0xfff4dd98))),
          ),
          TextSpan(text: label.substring(match.end)),
        ],
      ),
      style: style,
    );
  }
}

class _BookTile extends ConsumerWidget {
  const _BookTile({required this.book, this.query = '', this.leading = false});
  final _BookResult book;
  final String query;
  final bool leading;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final books = ref.watch(catalog).value ?? [];
    final category = book.categories.firstOrNull;
    final categoryName = he(c)
        ? books.where((b) => b.category == category).firstOrNull?.heCategory ??
              category
        : category;
    final visits =
        ref.watch(
          entries.select(
            (snapshot) => snapshot.value
                ?.where(
                  (r) =>
                      r['book'] == book.title &&
                      (r['kind'] == 'read' || r['kind'] == 'visit'),
                )
                .toList(),
          ),
        ) ??
        [];
    final total = visits.firstOrNull?['total'] as int? ?? 0;
    final read = visits.where((r) => r['kind'] == 'read').length;
    final progress = total > 0 ? (read / total).clamp(0, 1) : 0;
    final details = [
      book.author,
      categoryName,
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: leading
              ? Icon(Icons.menu_book_outlined, color: tone(c, amber))
              : null,
          title: _LookupHighlight(
            he(c) ? book.hebrew : book.title,
            query,
            serif.copyWith(fontSize: 19),
          ),
          subtitle: details.isEmpty
              ? null
              : _LookupHighlight(
                  details,
                  query,
                  TextStyle(fontSize: 13, color: tone(c, _homeMuted)),
                ),
          trailing: visits.isNotEmpty
              ? Chip(
                  label: Text(
                    total > 0
                        ? '${c.t.inReading} · ${(progress * 100).round()}%'
                        : c.t.inReading,
                  ),
                  visualDensity: VisualDensity.compact,
                )
              : const Icon(Icons.navigate_next),
          onTap: () {
            if (book.collection.isNotEmpty) {
              push(c, _BookCollection(book));
            } else {
              jump(c, book: book.title);
            }
          },
        ),
        const Divider(height: 1),
      ],
    );
  }
}

class _BookCollection extends ConsumerWidget {
  const _BookCollection(this.work);
  final _BookResult work;
  @override
  Widget build(BuildContext c, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(he(c) ? work.hebrew : work.title)),
    body: shell(
      asyncBody(ref.watch(catalog), (books) {
        final matches = books
            .where(
              (b) =>
                  b.catalogPath == work.collection ||
                  b.catalogPath.startsWith('${work.collection}/'),
            )
            .toList();
        if (matches.isEmpty) return empty(c.t.noResults);
        return ListView.builder(
          padding: inset,
          itemCount: matches.length,
          itemBuilder: (_, i) =>
              _BookTile(book: _BookResult.catalog(matches[i])),
        );
      }, () => ref.invalidate(catalog)),
    ),
  );
}

class _AuthorPage extends HookConsumerWidget {
  const _AuthorPage({required this.slug, this.initial = const {}});
  final String slug;
  final Map initial;

  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t;
    final provider = authorProfile(slug);
    final profile = ref.watch(provider);
    final identity =
        profile.value?['primaryTitle'] ??
        {'he': initial['title_he'], 'en': initial['title_en']};
    final title = bilingual(identity, he(c));
    final state = ref.watch(entries);
    final following =
        state.value?.any((r) => r['id'] == 'author/$slug') ?? false;
    final input = useTextEditingController();
    final query = useQuery(input);
    final category = useState('');
    final fullText = useState(false);
    final expandedBio = useState(false);
    final page = useState(0);
    final catalogBooks = ref.watch(catalog).value ?? [];
    useEffect(() {
      page.value = 0;
      return null;
    }, [query, category.value, fullText.value]);
    final props = profile.value?['properties'] as Map? ?? {};
    final era = props['era']?['value'] ?? initial['era'];
    final period = _periods(t)[era];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          period == null ? t.authors : '${t.authors} › $period',
          style: const TextStyle(fontFamily: 'Heebo', fontSize: 15),
        ),
        actions: [
          IconButton(
            tooltip: following ? t.unfollowAuthor : t.followAuthor,
            icon: Icon(following ? Icons.bookmark : Icons.bookmark_border),
            onPressed: !state.hasValue || title.isEmpty
                ? null
                : () => writeLocal(c, ref, (db) async {
                    if (following) {
                      await journal.record('author/$slug').delete(db);
                    } else {
                      await putEntry(db, 'author', slug, {
                        'slug': slug,
                        'he': bilingual(identity, true),
                        'ref': bilingual(identity, false),
                      });
                    }
                  }),
          ),
        ],
      ),
      body: shell(
        asyncBody(profile, (data) {
          final works = _authorWorks(data, '', era is String ? era : '');
          final biography = bilingual(data['description'], he(c));
          final longBio = biography.length > 200;
          final places =
              (he(c)
                      ? ['heBirthPlace', 'heDeathPlace']
                      : ['birthPlace', 'deathPlace'])
                  .map((key) => clean(props[key]?['value']))
                  .where((s) => s.isNotEmpty)
                  .toSet();
          final metadata = [
            ...places,
            bilingual(data['timePeriod']?['yearRange'], he(c)).replaceAllMapped(
              RegExp(r'\d+\s*[–-]\s*\d+'),
              (m) => '\u2066${m[0]}\u2069',
            ),
          ].where((s) => s.isNotEmpty).join(' · ');
          final categories = <String, String>{};
          for (final work in works) {
            final key = work.categories.firstOrNull;
            if (key == null) continue;
            categories[key] = he(c)
                ? catalogBooks
                          .where((b) => b.category == key)
                          .firstOrNull
                          ?.heCategory ??
                      key
                : key;
          }
          final selected = works.where(
            (b) =>
                category.value.isEmpty || b.categories.contains(category.value),
          );
          final matches = selected
              .where((b) => b.titleMatches(_normalizeTitle(query)))
              .toList();
          final keys = categories.keys.toList();
          final paths = <String>{};
          if (fullText.value && query.isNotEmpty) {
            for (final book in catalogBooks) {
              if (selected.any(
                (b) => b.collection.isEmpty
                    ? b.title == book.title
                    : book.catalogPath == b.collection ||
                          book.catalogPath.startsWith('${b.collection}/'),
              )) {
                paths.add(book.searchPath);
              }
            }
          }
          return ListView(
            padding: inset,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              Text(title, style: serif.copyWith(fontSize: 38)),
              if (metadata.isNotEmpty)
                Text(metadata, style: TextStyle(color: tone(c, _homeMuted))),
              if (biography.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    biography,
                    maxLines: longBio && !expandedBio.value ? 4 : null,
                    overflow: longBio && !expandedBio.value
                        ? TextOverflow.ellipsis
                        : null,
                  ),
                ),
                if (longBio)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: () => expandedBio.value = !expandedBio.value,
                      child: Text(expandedBio.value ? t.showLess : t.showAll),
                    ),
                  ),
              ],
              TextField(
                controller: input,
                decoration: InputDecoration(
                  hintText: t.searchAuthorWorks,
                  prefixIcon: const Icon(Icons.search),
                ),
                textInputAction: TextInputAction.search,
              ),
              choices(
                [t.allBooks, ...categories.values],
                keys.indexOf(category.value) + 1,
                (i) => category.value = i == 0 ? '' : keys[i - 1],
              ),
              if (query.isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilterChip(
                    label: Text(t.searchTexts),
                    selected: fullText.value,
                    onSelected: (checked) => fullText.value = checked,
                  ),
                ),
              if (fullText.value && query.isNotEmpty)
                if (paths.isNotEmpty)
                  _Hits(
                    query: (
                      term: query,
                      type: 'text',
                      paths: paths.join('|'),
                      exact: false,
                      chronological: false,
                      page: page.value,
                      lang: '',
                    ),
                    onPage: (i) => page.value = i,
                  )
                else
                  empty(t.noResults)
              else ...[
                if (matches.isEmpty) empty(t.noResults),
                for (final book in matches) _BookTile(book: book, query: query),
              ],
            ],
          );
        }, () => ref.invalidate(provider)),
      ),
    );
  }
}
