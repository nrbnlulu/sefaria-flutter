import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:flutter_localizations/flutter_localizations.dart';

import 'library.dart';
import 'i18n/strings.g.dart';

const ink = Color(0xff183c36);
const paper = Color(0xfffaf8f1);
const gold = Color(0xffc4a66c);
const serif = TextStyle(fontFamily: 'serif', color: ink);

void main() =>
    runApp(TranslationProvider(child: const ProviderScope(child: ReaderApp())));

class ReaderApp extends StatelessWidget {
  const ReaderApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: context.t.app,
    locale: TranslationProvider.of(context).flutterLocale,
    supportedLocales: AppLocaleUtils.supportedLocales,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: ink, surface: paper),
      scaffoldBackgroundColor: paper,
      dividerColor: const Color(0xffdad7ca),
      appBarTheme: const AppBarTheme(
        backgroundColor: paper,
        foregroundColor: ink,
      ),
    ),
    home: const LibraryPage(),
  );
}

void openText(BuildContext context, String reference) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => ReaderPage(initial: reference)),
  );
}

class LibraryPage extends HookConsumerWidget {
  const LibraryPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final isHebrew = TranslationProvider.of(context).locale == AppLocale.he;
    final tab = useState(0);
    final query = useTextEditingController();
    final input = useListenable(query).text.trim().toLowerCase();
    final selected = useState<String?>(null);
    final books = ref.watch(catalog);
    final matches = useMemoized(
      () => (books.value ?? const <Book>[])
          .where(
            (b) =>
                (selected.value == null || b.category == selected.value) &&
                (b.title.toLowerCase().contains(input) ||
                    b.hebrew.contains(input)),
          )
          .toList(),
      [books.value, selected.value, input],
    );
    final categories = useMemoized(
      () => {
        for (final b in books.value ?? const <Book>[]) b.category: b.heCategory,
      },
      [books.value],
    );
    final saved = ref.watch(savedRefs);
    final library = tab.value == 0;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_stories_outlined),
            SizedBox(width: 10),
            Text(t.app, style: TextStyle(fontFamily: 'serif', fontSize: 24)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: t.locale,
            icon: const Icon(Icons.language),
            onPressed: () => LocaleSettings.setLocale(
              isHebrew ? AppLocale.en : AppLocale.he,
            ),
          ),
        ],
        centerTitle: false,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab.value,
        onDestinationSelected: (i) => tab.value = i,
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.local_library_outlined),
            label: t.library,
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmarks_outlined),
            label: t.saved,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: CustomScrollView(
            key: PageStorageKey(tab.value),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                sliver: SliverList.list(
                  children: [
                    if (library)
                      Container(
                        decoration: BoxDecoration(
                          color: ink,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            const Positioned.fill(
                              child: CustomPaint(painter: _ArchPainter()),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.room,
                                    style: TextStyle(
                                      color: gold,
                                      letterSpacing: 2,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Text(
                                    t.beginning,
                                    style: TextStyle(
                                      color: paper,
                                      fontFamily: 'serif',
                                      fontSize: 33,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        openText(context, 'Genesis 1'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: paper,
                                      side: const BorderSide(color: gold),
                                    ),
                                    icon: const Icon(Icons.menu_book, size: 16),
                                    label: Text(t.genesis),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    Text(
                      library ? t.explore : t.savedPassages,
                      style: serif.copyWith(fontSize: 30, height: 2.2),
                    ),
                    if (library) ...[
                      TextField(
                        controller: query,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          hintText: t.search,
                          border: const OutlineInputBorder(),
                          suffixIcon: input.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: query.clear,
                                  icon: const Icon(Icons.clear),
                                  tooltip: t.clear,
                                ),
                        ),
                      ),
                      if (categories.isNotEmpty)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                for (final name in <String?>[
                                  null,
                                  ...categories.keys,
                                ])
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(
                                        name == null
                                            ? t.all
                                            : isHebrew
                                            ? categories[name]!
                                            : name,
                                      ),
                                      selected: selected.value == name,
                                      onSelected: (_) => selected.value = name,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ] else
                      Text(t.offline),
                  ],
                ),
              ),
              if (library)
                books.when(
                  data: (_) => matches.isEmpty
                      ? _message(t.noTitles)
                      : _rows(
                          matches.length,
                          (i) => ListTile(
                            title: Text(
                              isHebrew ? matches[i].hebrew : matches[i].title,
                              style: serif.copyWith(fontSize: 20),
                            ),
                            subtitle: Text(
                              isHebrew
                                  ? matches[i].heCategory
                                  : matches[i].category,
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => openText(context, matches[i].title),
                          ),
                        ),
                  error: (_, _) =>
                      _retry(t.libraryError, () => ref.invalidate(catalog)),
                  loading: _loading,
                )
              else
                saved.when(
                  data: (keys) => keys.isEmpty
                      ? _message(t.saveHint)
                      : _rows(
                          keys.length,
                          (i) => ListTile(
                            leading: const Icon(Icons.offline_pin_outlined),
                            title: Text(
                              isHebrew ? keys[i].hebrew : keys[i].reference,
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => openText(context, keys[i].reference),
                          ),
                        ),
                  error: (_, _) =>
                      _retry(t.savedError, () => ref.invalidate(savedRefs)),
                  loading: _loading,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _rows(int count, Widget Function(int) row) => SliverPadding(
  padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
  sliver: SliverList.separated(
    itemCount: count,
    itemBuilder: (_, i) => row(i),
    separatorBuilder: (_, _) => const Divider(height: 1),
  ),
);
Widget _message(String text) => SliverToBoxAdapter(
  child: Padding(padding: const EdgeInsets.all(24), child: Text(text)),
);
Widget _loading() => const SliverToBoxAdapter(child: LinearProgressIndicator());
Widget _retry(String text, VoidCallback retry) => SliverToBoxAdapter(
  child: ListTile(
    title: Text(text),
    trailing: TextButton(onPressed: retry, child: Text(t.retry)),
  ),
);

class _ArchPainter extends CustomPainter {
  const _ArchPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xff416158)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final x = size.width + 8;
    for (double r = 25; r < math.min(240, size.width * .43); r += 11) {
      canvas.drawPath(
        Path()
          ..moveTo(x - r, size.height)
          ..lineTo(x - r, size.height * .68)
          ..arcToPoint(
            Offset(x + r, size.height * .68),
            radius: Radius.circular(r),
          ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ArchPainter oldDelegate) => false;
}

enum Language { hebrew, both, english }

void showCommentaries(
  BuildContext context,
  Passage passage,
  int index,
  Language language,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => FractionallySizedBox(
      heightFactor: .78,
      child: SafeArea(
        child: _CommentaryPanel(
          passage: passage,
          index: index,
          language: language,
        ),
      ),
    ),
  );
}

class _CommentaryPanel extends ConsumerWidget {
  const _CommentaryPanel({
    required this.passage,
    required this.index,
    required this.language,
  });
  final Passage passage;
  final int index;
  final Language language;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final hebrew = TranslationProvider.of(context).locale == AppLocale.he;
    final source = passage.segmentRef(index);
    final provider = commentaries(source);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              '${t.commentaries} · ${hebrew ? '${passage.heReference}:${index + 1}' : source}',
              style: serif.copyWith(fontSize: 24),
            ),
          ),
        ),
        ref
            .watch(provider)
            .when(
              loading: _loading,
              error: (_, _) =>
                  _retry(t.linksError, () => ref.invalidate(provider)),
              data: (comments) => comments.isEmpty
                  ? _message(t.noComments)
                  : _rows(comments.length, (i) {
                      final item = comments[i];
                      final showHe =
                          item.hebrew.isNotEmpty &&
                          (language != Language.english ||
                              item.english.isEmpty);
                      final showEn =
                          item.english.isNotEmpty &&
                          (language != Language.hebrew || item.hebrew.isEmpty);
                      return Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              hebrew ? item.heTitle : item.title,
                              style: serif.copyWith(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (showHe)
                              SelectableText(
                                item.hebrew,
                                textDirection: TextDirection.rtl,
                                style: serif.copyWith(
                                  fontSize: 20,
                                  height: 1.55,
                                ),
                              ),
                            if (showEn)
                              SelectableText(
                                item.english,
                                textDirection: TextDirection.ltr,
                                style: serif.copyWith(
                                  fontSize: 18,
                                  height: 1.5,
                                ),
                              ),
                            if (!showHe && !showEn) Text(t.missing),
                          ],
                        ),
                      );
                    }),
            ),
      ],
    );
  }
}

class ReaderPage extends HookConsumerWidget {
  const ReaderPage({super.key, required this.initial});
  final String initial;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final isHebrew = TranslationProvider.of(context).locale == AppLocale.he;
    final current = useState(initial);
    final mode = useState(Language.hebrew);
    final result = ref.watch(passage(current.value));
    final saved = ref.watch(savedRefs);
    final busy = useState(false);
    final text = result.value;
    final hasCopy =
        saved.value?.any((key) => key.reference == text?.reference) ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          (isHebrew ? text?.heReference : text?.reference) ?? t.reading,
          style: serif,
        ),
        actions: [
          if (text != null)
            TextButton.icon(
              icon: Icon(hasCopy ? Icons.bookmark : Icons.bookmark_border),
              label: Text(hasCopy ? t.isSaved : t.save),
              onPressed: busy.value || !saved.hasValue
                  ? null
                  : () async {
                      busy.value = true;
                      try {
                        await setSaved(
                          await ref.read(database.future),
                          text,
                          !hasCopy,
                        );
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(t.saveError)));
                        }
                      } finally {
                        if (context.mounted) busy.value = false;
                      }
                    },
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: CustomScrollView(
            key: ValueKey(current.value),
            slivers: [
              ...result.when(
                data: (p) {
                  final n = math.max(p.hebrew.length, p.english.length);
                  return <Widget>[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isHebrew ? p.heReference : p.reference,
                              style: serif.copyWith(fontSize: 32),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              children: [
                                for (final lang in Language.values)
                                  ChoiceChip(
                                    label: Text(switch (lang) {
                                      Language.both => t.both,
                                      Language.hebrew => t.hebrew,
                                      Language.english => t.english,
                                    }),
                                    selected: mode.value == lang,
                                    onSelected: (_) => mode.value = lang,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    _message(t.commentHint),
                    if (n == 0 ||
                        mode.value == Language.hebrew &&
                            p.hebrew.every((s) => s.isEmpty) ||
                        mode.value == Language.english &&
                            p.english.every((s) => s.isEmpty))
                      _message(t.missing)
                    else
                      _rows(
                        n,
                        (i) => InkWell(
                          onTap: () =>
                              showCommentaries(context, p, i, mode.value),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: Text('${i + 1}')),
                                    TextButton.icon(
                                      icon: const Icon(
                                        Icons.forum_outlined,
                                        size: 16,
                                      ),
                                      onPressed: () => showCommentaries(
                                        context,
                                        p,
                                        i,
                                        mode.value,
                                      ),
                                      label: Text(
                                        t.commentaries,
                                        style: const TextStyle(
                                          color: Color(0xff79633d),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (mode.value != Language.english &&
                                    i < p.hebrew.length)
                                  SelectableText(
                                    p.hebrew[i],
                                    onTap: () => showCommentaries(
                                      context,
                                      p,
                                      i,
                                      mode.value,
                                    ),
                                    textDirection: TextDirection.rtl,
                                    style: serif.copyWith(
                                      fontSize: 25,
                                      height: 1.6,
                                    ),
                                  ),
                                if (mode.value != Language.hebrew &&
                                    i < p.english.length)
                                  SelectableText(
                                    p.english[i],
                                    onTap: () => showCommentaries(
                                      context,
                                      p,
                                      i,
                                      mode.value,
                                    ),
                                    textDirection: TextDirection.ltr,
                                    style: serif.copyWith(
                                      fontSize: 19,
                                      height: 1.55,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    _message(
                      [
                        t.source,
                        isHebrew ? p.heVersions : p.versions,
                      ].where((s) => s.isNotEmpty).join(' · '),
                    ),
                    SliverToBoxAdapter(
                      child: SafeArea(
                        top: false,
                        child: Wrap(
                          alignment: WrapAlignment.spaceAround,
                          children: [
                            if (p.previous != null)
                              TextButton(
                                onPressed: () => current.value = p.previous!,
                                child: Text(t.previous),
                              ),
                            if (p.next != null)
                              TextButton(
                                onPressed: () => current.value = p.next!,
                                child: Text(t.next),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ];
                },
                error: (_, _) => [
                  _retry(
                    t.openError,
                    () => ref.invalidate(passage(current.value)),
                  ),
                ],
                loading: () => [_loading()],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
