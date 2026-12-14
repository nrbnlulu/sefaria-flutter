part of 'main.dart';

String _commentatorName(BuildContext c, Commentary item) =>
    he(c) ? item.heAuthor : item.author;
String _commentatorEra(Translations t, Commentary item) =>
    _periods(t)[commentaryEra(item.periodStart)] ?? t.unknownPeriod;
String _commentatorDates(Commentary item) =>
    item.period.isEmpty ? '' : '\u2066${item.period}\u2069';
String _eraSpan(Translations t, String era) => (switch (era) {
  'RI' => t.rishonimSpan,
  'AH' => t.acharonimSpan,
  'CO' => t.modernSpan,
  _ => '',
}).replaceAllMapped(RegExp(r'\d+–\d+'), (m) => '\u2066${m[0]}\u2069');

class _CommentatorPins extends ConsumerWidget {
  const _CommentatorPins({
    required this.authors,
    required this.active,
    required this.select,
  });
  final List<Commentary> authors;
  final String active;
  final ValueChanged<String> select;

  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final pins = ref.watch(pinnedCommentators);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 6,
        children: [
          for (final item in authors.where(
            (item) => pins.contains(item.author),
          ))
            Semantics(
              identifier: 'pinned-commentator-${item.author}',
              child: ChoiceChip(
                label: Text(_commentatorName(c, item)),
                selected: active == item.author,
                onSelected: (_) => select(item.author),
              ),
            ),
        ],
      ),
    );
  }
}

class _CommentaryReading extends HookConsumerWidget {
  const _CommentaryReading({
    required this.items,
    required this.p,
    required this.index,
    required this.lang,
    required this.selected,
    required this.select,
    this.available = const [],
    this.status,
    this.onAlongside,
    required this.targum,
    this.compact = false,
    this.peek = false,
    this.pin,
    this.lockedBanner,
  });
  final List<Commentary> items;
  final Passage p;
  final int index;
  final Language lang;
  final String? selected;
  final ValueChanged<String> select;
  final List<Commentary> available;
  final Widget? status;
  final VoidCallback? onAlongside;
  final bool targum;
  final bool compact, peek;
  final Widget? pin, lockedBanner;

  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final authors = commentatorList([...available, ...items]);
    final selectedIndex = authors.indexWhere((item) => item.author == selected);
    final currentIndex = selectedIndex < 0 ? 0 : selectedIndex;
    final current = authors[currentIndex];
    final chosen = items
        .where((item) => item.author == current.author)
        .toList();
    final t = c.t;
    final name = _commentatorName(c, current);
    final verse = he(c)
        ? '${p.heReference.split(' ').last}:${number(c, index + 1)}'
        : p.segmentRef(index);
    const actionStyle = ButtonStyle(
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
    );
    Future<void> pick() async {
      final author = await sheet<String>(
        c,
        _CommentatorPicker(
          items: [...available, ...items],
          active: current.author,
          targum: targum,
          label: he(c)
              ? '${p.heReference}:${number(c, index + 1)}'
              : p.segmentRef(index),
        ),
        heightFactor: .92,
      );
      if (c.mounted && author != null) select(author);
    }

    void note(Commentary item) {
      final english = lang == Language.english
          ? item.english.isNotEmpty
          : item.hebrew.isEmpty;
      final text = english ? item.english : item.hebrew;
      if (text.isEmpty) return;
      editAnnotation(
        c,
        ref,
        p,
        index,
        text: text,
        start: 0,
        end: text.length,
        english: english,
        commentary: item,
      );
    }

    if (compact) {
      final switcher = Row(
        children: [
          IconButton(
            key: const ValueKey('previous-commentator'),
            tooltip: targum ? t.previousTargum : t.previousCommentator,
            onPressed: currentIndex == 0
                ? null
                : () => select(authors[currentIndex - 1].author),
            icon: const Icon(Icons.arrow_back_ios_new, size: 15),
          ),
          Expanded(
            child: Semantics(
              identifier: 'choose-commentator',
              button: true,
              child: InkWell(
                key: const ValueKey('choose-commentator'),
                onTap: pick,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      spacing: 4,
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '· $verse',
                          style: TextStyle(
                            fontSize: 11,
                            color: _readingGold(c),
                          ),
                        ),
                        Text(
                          '${currentIndex + 1}/${authors.length}',
                          style: const TextStyle(fontSize: 10),
                        ),
                      ],
                    ),
                    Text(
                      [
                        _commentatorEra(t, current),
                        _commentatorDates(current),
                      ].where((s) => s.isNotEmpty).join(' · '),
                      style: TextStyle(
                        fontSize: 11,
                        color: tone(c, _homeMuted),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('next-commentator'),
            tooltip: targum ? t.nextTargum : t.nextCommentator,
            onPressed: currentIndex + 1 == authors.length
                ? null
                : () => select(authors[currentIndex + 1].author),
            icon: const Icon(Icons.arrow_forward_ios, size: 15),
          ),
          ?pin,
          if (!peek) ...[
            IconButton(
              tooltip: t.alongside,
              onPressed: onAlongside,
              icon: const Icon(Icons.vertical_split_outlined, size: 17),
            ),
            IconButton(
              key: ValueKey('commentary-note-${chosen.firstOrNull?.title}'),
              tooltip: t.selectionNote,
              onPressed: chosen.isEmpty ? null : () => note(chosen.first),
              icon: const Icon(Icons.chat_bubble_outline, size: 17),
            ),
          ],
        ],
      );
      final controls = IconButtonTheme(
        data: IconButtonThemeData(
          style: IconButton.styleFrom(
            minimumSize: const Size(34, 36),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
        child: SizedBox(height: 44, child: switcher),
      );
      if (peek) return Center(child: lockedBanner ?? controls);
      return Column(
        children: [
          controls,
          const Divider(height: 1),
          ?lockedBanner,
          Expanded(
            child:
                status ??
                ListView.builder(
                  key: ValueKey('commentary-text-${current.author}-$index'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  itemCount: chosen.length,
                  itemBuilder: (_, i) {
                    final text = _commentText(chosen[i], lang);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SelectableText(
                        text.isEmpty ? t.missing : text,
                        style: sourceStyle(text)
                            .copyWith(height: 1.53, fontSize: 19),
                      ),
                    );
                  },
                ),
          ),
        ],
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Row(
            spacing: 6,
            children: [
              IconButton.outlined(
                key: const ValueKey('previous-commentator'),
                tooltip: targum ? t.previousTargum : t.previousCommentator,
                onPressed: currentIndex == 0
                    ? null
                    : () => select(authors[currentIndex - 1].author),
                icon: const Icon(Icons.arrow_back_ios_new, size: 18),
              ),
              Expanded(
                child: Semantics(
                  identifier: 'choose-commentator',
                  button: true,
                  child: Material(
                    color: tone(c, paper),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: tone(c, line)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: const ValueKey('choose-commentator'),
                      onTap: pick,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    targum
                                        ? '$name · $verse'
                                        : t.commentatorOn(
                                            author: name,
                                            source: verse,
                                          ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: serif.copyWith(fontSize: 21),
                                  ),
                                ),
                                const Icon(Icons.keyboard_arrow_down, size: 18),
                              ],
                            ),
                            Text(
                              [
                                _commentatorEra(t, current),
                                _commentatorDates(current),
                              ].where((s) => s.isNotEmpty).join(' · '),
                              style: TextStyle(
                                fontSize: 11,
                                color: tone(c, _homeMuted),
                              ),
                            ),
                            Text(
                              t.commentatorPosition(
                                position: currentIndex + 1,
                                total: authors.length,
                              ),
                              style: TextStyle(
                                fontSize: 11,
                                color: tone(c, _homeMuted),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              IconButton.outlined(
                key: const ValueKey('next-commentator'),
                tooltip: targum ? t.nextTargum : t.nextCommentator,
                onPressed: currentIndex == authors.length - 1
                    ? null
                    : () => select(authors[currentIndex + 1].author),
                icon: const Icon(Icons.arrow_forward_ios, size: 18),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Divider(height: 1),
        Expanded(
          child:
              status ??
              ListView.builder(
                key: ValueKey('commentary-text-${current.author}-$index'),
                padding: inset,
                itemCount: chosen.length,
                itemBuilder: (_, i) {
                  final item = chosen[i];
                  final text = _commentText(item, lang);
                  final noteEnglish = lang == Language.english
                      ? item.english.isNotEmpty
                      : item.hebrew.isEmpty;
                  final noteText = noteEnglish ? item.english : item.hebrew;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        he(c) ? item.heTitle : item.title,
                        style: TextStyle(color: tone(c, amber), fontSize: 12),
                      ),
                      SelectableText(
                        text.isEmpty ? t.missing : text,
                        style: sourceStyle(text)
                            .copyWith(height: 1.7, fontSize: 20),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          FilledButton(
                            style: actionStyle,
                            onPressed:
                                onAlongside ?? () => Navigator.pop(c, item),
                            child: Text(t.alongside),
                          ),
                          OutlinedButton(
                            style: actionStyle,
                            key: ValueKey('commentary-note-${item.title}'),
                            onPressed: noteText.isEmpty
                                ? null
                                : () => editAnnotation(
                                    c,
                                    ref,
                                    p,
                                    index,
                                    text: noteText,
                                    start: 0,
                                    end: noteText.length,
                                    english: noteEnglish,
                                    commentary: item,
                                  ),
                            child: Text(t.selectionNote),
                          ),
                          OutlinedButton(
                            style: actionStyle,
                            onPressed: () =>
                                editMark(c, ref, p, index, comment: item),
                            child: Text(t.save),
                          ),
                        ],
                      ),
                      const Divider(height: 28),
                    ],
                  );
                },
              ),
        ),
      ],
    );
  }
}

class _CommentatorPicker extends HookConsumerWidget {
  const _CommentatorPicker({
    required this.items,
    required this.active,
    required this.label,
    required this.targum,
  });
  final List<Commentary> items;
  final String active, label;
  final bool targum;

  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final input = useTextEditingController();
    final query = _normalizeTitle(useListenable(input).text);
    final editing = useState(false);
    final closed = useState({'RI'});
    final authors = commentatorList(items);
    final byAuthor = {for (final item in authors) item.author: item};
    final groups = commentaryGroups(items);
    final pins = ref.watch(pinnedCommentators);
    final t = c.t;
    final favorites = targum ? t.myTargums : t.myCommentators;
    final rows = <({String era, String? author})>[];
    final counts = <String, int>{};
    for (final group in groups.entries) {
      final matches = group.value
          .where(
            (name) =>
                query.isEmpty ||
                items
                    .where((item) => item.author == name)
                    .any(
                      (item) => [
                        item.author,
                        item.heAuthor,
                        item.title,
                        item.heTitle,
                      ].any((value) => _normalizeTitle(value).contains(query)),
                    ),
          )
          .toList();
      if (matches.isEmpty) continue;
      counts[group.key] = matches.length;
      rows.add((era: group.key, author: null));
      if (query.isNotEmpty || !closed.value.contains(group.key)) {
        rows.addAll(matches.map((name) => (era: group.key, author: name)));
      }
    }
    void choose(String name) => Navigator.pop(c, name);
    Future<void> togglePin(Commentary item) => writeLocal(
      c,
      ref,
      (db) => setCommentatorPinned(db, item, !pins.contains(item.author)),
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      targum
                          ? t.targumsOn(count: authors.length)
                          : t.commentatorsOn(count: authors.length),
                      style: TextStyle(
                        fontSize: 12,
                        color: tone(c, _homeMuted),
                      ),
                    ),
                    Text(label, style: serif),
                  ],
                ),
              ),
              IconButton(
                tooltip: t.close,
                onPressed: () => Navigator.pop(c),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        Padding(
          padding: inset,
          child: TextField(
            key: const ValueKey('commentator-search'),
            controller: input,
            decoration: InputDecoration(
              hintText: targum ? t.searchTargum : t.searchCommentator,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: t.clear,
                      onPressed: input.clear,
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
        ),
        if (query.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        favorites,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('edit-commentator-pins'),
                      onPressed: () => editing.value = !editing.value,
                      child: Text(editing.value ? t.done : t.edit),
                    ),
                  ],
                ),
                if (authors.any((item) => pins.contains(item.author)))
                  _CommentatorPins(
                    authors: authors,
                    active: active,
                    select: (name) => editing.value
                        ? togglePin(byAuthor[name]!)
                        : choose(name),
                  )
                else
                  Text(
                    editing.value
                        ? (targum ? t.editTargumHint : t.editCommentatorHint)
                        : (targum ? t.pinTargumHint : t.pinCommentatorHint),
                    style: TextStyle(fontSize: 12, color: tone(c, _homeMuted)),
                  ),
              ],
            ),
          ),
        const Divider(height: 1),
        Expanded(
          child: rows.isEmpty
              ? empty(targum ? t.noResults : t.noCommentatorMatches)
              : ListView.builder(
                  key: ValueKey('commentator-results-$query'),
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final row = rows[i];
                    if (row.author == null) {
                      final open =
                          query.isNotEmpty || !closed.value.contains(row.era);
                      return Semantics(
                        identifier: 'commentator-era-${row.era}',
                        expanded: open,
                        child: ListTile(
                          key: ValueKey('commentator-era-${row.era}'),
                          tileColor: tone(c, paper),
                          title: Text(
                            _periods(t)[row.era] ?? t.unknownPeriod,
                            style: serif.copyWith(fontSize: 18),
                          ),
                          subtitle: _eraSpan(t, row.era).isEmpty
                              ? null
                              : Text(
                                  _eraSpan(t, row.era),
                                  style: const TextStyle(fontSize: 12),
                                ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: tone(c, _progressTrack),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text('${counts[row.era]}'),
                              ),
                              Icon(
                                open ? Icons.expand_less : Icons.expand_more,
                              ),
                            ],
                          ),
                          onTap: () => closed.value = {
                            ...closed.value.where((era) => era != row.era),
                            if (open) row.era,
                          },
                        ),
                      );
                    }
                    final item = byAuthor[row.author]!;
                    final pinned = pins.contains(item.author);
                    return Semantics(
                      identifier: 'commentator-row-${item.author}',
                      child: ListTile(
                        key: ValueKey('commentator-row-${item.author}'),
                        selected: active == item.author,
                        selectedTileColor: tone(c, const Color(0xffdce3ec)),
                        title: Text(
                          _commentatorName(c, item),
                          style: serif.copyWith(fontSize: 18),
                        ),
                        subtitle: item.period.isEmpty
                            ? null
                            : Text(
                                _commentatorDates(item),
                                style: const TextStyle(fontSize: 12),
                              ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (active == item.author)
                              Text(
                                t.currentCommentator,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: tone(c, navy),
                                ),
                              ),
                            if (editing.value)
                              IconButton(
                                key: ValueKey('pin-commentator-${item.author}'),
                                tooltip: pinned
                                    ? (targum
                                          ? t.unpinTargum
                                          : t.unpinCommentator)
                                    : (targum ? t.pinTargum : t.pinCommentator),
                                onPressed: () => togglePin(item),
                                icon: Icon(
                                  pinned ? Icons.star : Icons.star_border,
                                ),
                                color: tone(c, amber),
                              )
                            else if (pinned)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  start: 8,
                                ),
                                child: Icon(
                                  Icons.star,
                                  size: 18,
                                  color: tone(c, amber),
                                  semanticLabel: favorites,
                                ),
                              ),
                          ],
                        ),
                        onTap: () => editing.value
                            ? togglePin(item)
                            : choose(item.author),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
