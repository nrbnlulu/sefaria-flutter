part of 'main.dart';

class _ReadingMap extends HookWidget {
  const _ReadingMap({
    required this.passage,
    required this.current,
    required this.history,
    required this.read,
    required this.available,
    required this.jump,
    required this.bookSummary,
  });

  final Passage passage;
  final int current;
  final Map<int, ReadingHistory> history;
  final Set<int> read;
  final List<bool> available;
  final ({int from, int to})? jump;
  final String bookSummary;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = Theme.of(context).colorScheme;
    final selected = useState(current);
    final count = available.length;
    final indices = List.generate(count, (i) => i);
    String label(int i) => number(context, i + 1);
    bool unread(int i) =>
        available[i] && !read.contains(i) && (history[i]?.count ?? 0) == 0;
    String status(int i) {
      final result = history[i];
      if (result != null && result.count > 0) {
        return t.readTimes(count: result.count);
      }
      if (read.contains(i)) return t.passageRead;
      return result?.skimmed == true ? t.skimmed : t.passageUnread;
    }

    final next =
        indices.where((i) => i > current && unread(i)).firstOrNull ??
        indices.where(unread).firstOrNull;
    final skipped = indices
        .where(
          (i) => jump != null && i > jump!.from && i < jump!.to && unread(i),
        )
        .toList();
    final gaps = <({int start, int end})>[];
    for (final i in skipped) {
      if (gaps.isNotEmpty && gaps.last.end == i - 1) {
        final previous = gaps.removeLast();
        gaps.add((start: previous.start, end: i));
      } else {
        gaps.add((start: i, end: i));
      }
    }
    final lastRead = history[selected.value]?.lastRead;
    void start(int index) => Navigator.pop(context, index);

    return ListView(
      padding: inset,
      children: [
        sheetHeading(context, t.readingMap),
        Text(he(context) ? passage.heReference : passage.reference),
        Text(bookSummary),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 62,
            mainAxisExtent: 48,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
          ),
          itemCount: count,
          itemBuilder: (_, i) {
            final passes = history[i]?.count ?? 0;
            final marked = passes > 0 || read.contains(i);
            final fill = passes >= 2
                ? _readingTint(passes)
                : marked
                ? _readingBlue.withValues(alpha: .3)
                : colors.surface;
            final shape = RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
              side: BorderSide(
                color: i == current
                    ? _readingGold(context)
                    : i == selected.value
                    ? colors.onSurface
                    : colors.outlineVariant,
                width: i == current || i == selected.value ? 2 : 1,
              ),
            );
            return Semantics(
              label: '${t.currentPassage(verse: label(i))}: ${status(i)}',
              selected: i == selected.value,
              child: Material(
                color: fill,
                shape: shape,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: ValueKey('reading-map-source-$i'),
                  onTap: () => selected.value = i,
                  child: ExcludeSemantics(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          label(i),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: passes >= 3
                                ? ink
                                : passes == 2
                                ? Colors.white
                                : null,
                          ),
                        ),
                        if (passes >= 2)
                          Text(
                            '×$passes',
                            style: TextStyle(
                              fontSize: 10,
                              color: passes >= 3 ? ink : Colors.white,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('${label(selected.value)} · ${status(selected.value)}'),
          subtitle: lastRead == null
              ? null
              : Text(
                  t.lastReading(
                    date: MaterialLocalizations.of(context).formatMediumDate(
                      DateTime.fromMillisecondsSinceEpoch(lastRead),
                    ),
                  ),
                ),
          trailing: OutlinedButton(
            onPressed: available[selected.value]
                ? () => start(selected.value)
                : null,
            child: Text(unread(selected.value) ? t.startHere : t.readAgain),
          ),
        ),
        if (gaps.isNotEmpty)
          ListTile(
            key: const ValueKey('reading-map-skipped'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              t.skippedSources(
                sources: gaps
                    .map(
                      (gap) => gap.start == gap.end
                          ? label(gap.start)
                          : '${label(gap.start)}–${label(gap.end)}',
                    )
                    .join(', '),
                target: label(jump!.to),
              ),
            ),
            trailing: TextButton(
              onPressed: () => start(skipped.first),
              child: Text(t.fillGap),
            ),
          ),
        if (next != null)
          FilledButton(
            onPressed: () => start(next),
            child: Text(t.nextUnread(source: label(next))),
          ),
      ],
    );
  }
}
