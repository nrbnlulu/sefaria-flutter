import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:kosher_dart/kosher_dart.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:sembast/sembast.dart';

import 'i18n/strings.g.dart';
import 'library.dart';
import 'study_data.dart';
part 'discovery.dart';
part 'reader.dart';
part 'personal.dart';

const navy = Color(0xff1f3a5f),
    paper = Color(0xfff7f3ea),
    ivory = Color(0xfffffdf8),
    line = Color(0xffe4dccb),
    amber = Color(0xff8a5a14),
    ink = Color(0xff1c1a17);
const serif = TextStyle(
  fontFamily: 'Frank Ruhl Libre',
  fontSize: 22,
  fontWeight: FontWeight.w600,
  color: ink,
);
const inset = EdgeInsets.symmetric(horizontal: 20, vertical: 12);
bool he(BuildContext c) => TranslationProvider.of(c).locale == AppLocale.he;
final formatter = HebrewDateFormatter()..hebrewFormat = true;
String number(BuildContext c, int n) =>
    he(c) && n > 0 && n < 1000 ? formatter.formatHebrewNumber(n) : '$n';
void main() =>
    runApp(TranslationProvider(child: const ProviderScope(child: ReaderApp())));

class ReaderApp extends StatelessWidget {
  const ReaderApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: context.t.app,
    debugShowCheckedModeBanner: false,
    locale: TranslationProvider.of(context).flutterLocale,
    supportedLocales: AppLocaleUtils.supportedLocales,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      fontFamily: 'Heebo',
      colorScheme: ColorScheme.fromSeed(
        seedColor: navy,
        surface: ivory,
      ).copyWith(primary: navy, secondary: amber, onSurface: ink),
      scaffoldBackgroundColor: paper,
      appBarTheme: const AppBarTheme(
        backgroundColor: paper,
        foregroundColor: ink,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Frank Ruhl Libre',
          fontSize: 30,
          fontWeight: FontWeight.bold,
          color: ink,
        ),
      ),
      dividerColor: line,
      cardTheme: CardThemeData(
        color: ivory,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: line),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: ivory,
        indicatorColor: Colors.transparent,
        height: 70,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: ivory,
        selectedColor: navy,
        showCheckmark: false,
        shape: const StadiumBorder(),
        side: const BorderSide(color: line),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ivory,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: line),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: line),
        ),
      ),
    ),
    home: const LibraryPage(),
  );
}

void push(BuildContext c, Widget page) =>
    Navigator.push(c, MaterialPageRoute<void>(builder: (_) => page));
void openText(BuildContext c, String reference, {int? index}) =>
    push(c, ReaderPage(reference: reference, index: index));
Widget shell(Widget child) => Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 840),
    child: child,
  ),
);
Widget panel(Widget child, {Color color = ivory}) => Container(
  width: double.infinity,
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: line),
  ),
  child: child,
);
Widget section(String title, [String? link, VoidCallback? action]) => Row(
  children: [
    Expanded(
      child: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
      ),
    ),
    if (link != null) TextButton(onPressed: action, child: Text(link)),
  ],
);
Widget choices(List<String> labels, int selected, ValueChanged<int> change) =>
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 7,
        children: [
          for (var i = 0; i < labels.length; i++)
            ChoiceChip(
              label: Text(
                labels[i],
                style: TextStyle(color: i == selected ? Colors.white : ink),
              ),
              selected: i == selected,
              onSelected: (_) => change(i),
            ),
        ],
      ),
    );
Widget textTabs(List<String> labels, int selected, ValueChanged<int> change) =>
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Semantics(
              selected: selected == i,
              button: true,
              child: InkWell(
                onTap: () => change(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: selected == i ? navy : line,
                        width: selected == i ? 3 : 1,
                      ),
                    ),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      color: selected == i ? navy : ink,
                      fontWeight: selected == i
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
Widget asyncBody<T>(
  AsyncValue<T> value,
  Widget Function(T) data,
  VoidCallback retry,
) => value.when(
  data: data,
  loading: () => const LinearProgressIndicator(),
  error: (_, _) => ListTile(
    title: Text(t.loadError),
    trailing: TextButton(onPressed: retry, child: Text(t.retry)),
  ),
);
Widget empty([String? msg]) =>
    Padding(padding: const EdgeInsets.all(18), child: Text(msg ?? t.empty));
Widget sheetHeading(BuildContext c, String text) => Padding(
  padding: inset,
  child: Row(
    children: [
      Expanded(child: Text(text, style: serif)),
      IconButton(
        tooltip: c.t.close,
        onPressed: () => Navigator.pop(c),
        icon: const Icon(Icons.close),
      ),
    ],
  ),
);
Future<T?> sheet<T>(BuildContext c, Widget child) => showModalBottomSheet<T>(
  context: c,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  backgroundColor: ivory,
  builder: (sheetContext) => Padding(
    padding: EdgeInsets.only(
      bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
    ),
    child: FractionallySizedBox(heightFactor: .82, child: shell(child)),
  ),
);
Future<void> writeLocal(
  BuildContext c,
  WidgetRef ref,
  Future<void> Function(Database) run,
) async {
  try {
    await run(await ref.read(database.future));
  } catch (_) {
    if (c.mounted) {
      ScaffoldMessenger.of(c)
          .showSnackBar(SnackBar(content: Text(c.t.saveError)));
    }
  }
}

List<Json> byKind(List<Json> rows, String kind) =>
    rows.where((r) => r['kind'] == kind).toList();
const featuredTopics = [
  ('chanukkah', 'חנוכה', 'Chanukkah'),
  ('teshuvah', 'תשובה', 'Teshuvah'),
  ('shabbat', 'שבת', 'Shabbat'),
  ('prayer', 'תפילה', 'Prayer'),
  ('love-your-neighbor-as-yourself', 'אהבת הבריות', 'Love of others'),
  ('tzedakah', 'צדקה', 'Tzedakah'),
];

class _Destination extends Notifier<int> {
  @override
  int build() => 0;
  void select(int value) => state = value;
}

final _destination = NotifierProvider<_Destination, int>(_Destination.new);
List<String> _labels(Translations t) => [
  t.library,
  t.topics,
  t.find,
  t.saved,
  t.progress,
];
Widget _navigation(BuildContext c, int active, ValueChanged<int> select) {
  final labels = _labels(c.t);
  const icons = [
    Icons.menu_book_outlined,
    Icons.tag,
    Icons.search,
    Icons.bookmark_border,
    Icons.bar_chart,
  ];
  return NavigationBar(
    selectedIndex: active,
    onDestinationSelected: select,
    destinations: [
      for (var i = 0; i < labels.length; i++)
        NavigationDestination(icon: Icon(icons[i]), label: labels[i]),
    ],
  );
}

class LibraryPage extends HookConsumerWidget {
  const LibraryPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(_destination);
    final select = ref.read(_destination.notifier).select;
    final t = context.t;
    final labels = _labels(t);
    final chosenLocale = ref.watch(
      entries.select(
        (s) => s.value
            ?.where((r) => r['id'] == 'preference/interface')
            .firstOrNull?['locale'],
      ),
    );
    useEffect(() {
      if (chosenLocale is String &&
          chosenLocale != LocaleSettings.currentLocale.languageCode) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) LocaleSettings.setLocaleRaw(chosenLocale);
        });
      }
      return null;
    }, [chosenLocale]);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: tab == 0 ? 80 : 56,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (tab == 0)
              Text(
                _greeting(context),
                style: const TextStyle(
                  fontFamily: 'Heebo',
                  fontSize: 14,
                  color: Color(0xff5e5850),
                ),
              ),
            Text(labels[tab]),
          ],
        ),
        actions: [
          if (tab == 2)
            TextButton(onPressed: () => select(0), child: Text(t.cancel)),
          IconButton(
            tooltip: t.locale,
            icon: const Icon(Icons.language),
            onPressed: () async {
              final locale = he(context) ? AppLocale.en : AppLocale.he;
              await LocaleSettings.setLocale(locale);
              if (context.mounted) {
                await writeLocal(
                  context,
                  ref,
                  (db) => putEntry(db, 'preference', 'interface', {
                    'locale': locale.languageCode,
                  }),
                );
              }
            },
          ),
        ],
      ),
      bottomNavigationBar: _navigation(context, tab, select),
      body: shell(switch (tab) {
        0 => _Home(change: select),
        1 => const _Topics(),
        2 => const _Search(),
        3 => const _Saved(),
        _ => const _Progress(),
      }),
    );
  }
}

String _greeting(BuildContext c) {
  final now = DateTime.now();
  final date = (HebrewDateFormatter()..hebrewFormat = he(c)).format(
    JewishDate.fromDateTime(now),
    pattern: 'dd MM',
  );
  final t = c.t;
  return '${now.hour < 12
      ? t.morning
      : now.hour < 18
      ? t.afternoon
      : t.evening} · $date';
}

class _Home extends ConsumerWidget {
  const _Home({required this.change});
  final ValueChanged<int> change;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t;
    final rows = ref.watch(entries).value ?? [];
    final visits = byKind(rows, 'visit');
    final first = visits.firstOrNull;
    final label = first == null
        ? (he(c) ? 'בראשית א׳' : 'Genesis 1')
        : recordTitle(c, first);
    final reads = byKind(
      rows,
      'read',
    ).where((r) => r['book'] == (first?['book'] ?? 'Genesis')).length;
    final total = first?['total'] as int? ?? 50;
    return ListView(
      padding: inset,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.search),
                label: Text(t.librarySearch),
                onPressed: () => change(2),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(onPressed: () => jump(c), child: Text(t.jump)),
          ],
        ),
        section(t.resume, t.allProgress, () => change(4)),
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: serif.copyWith(fontSize: 24)),
                        Text(
                          first == null
                              ? t.firstStudy
                              : '${t.stopped} · ${t.verse} ${number(c, (first['index'] as int) + 1)} · ${dateLabel(c, first)}',
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: () => openText(
                      c,
                      first?['ref'] as String? ?? 'Genesis 1',
                      index: first?['index'] as int?,
                    ),
                    child: Text(first == null ? t.genesis : t.continueReading),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: total > 0 ? (reads / total).clamp(0, 1) : 0,
                color: navy,
                backgroundColor: line,
              ),
              Text(
                total > 0
                    ? '$reads / $total ${t.chapters} · ${(100 * reads / total).round()}%'
                    : '$reads ${t.chapters}',
                style: const TextStyle(color: Color(0xff5e5850), fontSize: 12),
              ),
            ],
          ),
        ),
        for (final v
            in visits.skip(1).where((v) => v['book'] != first?['book']).take(1))
          ListTile(
            title: Text(recordTitle(c, v)),
            trailing: Builder(
              builder: (_) {
                final count = v['total'] as int? ?? 0;
                final done = byKind(
                  rows,
                  'read',
                ).where((r) => r['book'] == v['book']).length;
                final fraction = count > 0
                    ? (done / count).clamp(0, 1).toDouble()
                    : 0.0;
                return SizedBox(
                  width: 90,
                  child: Row(
                    children: [
                      Expanded(child: LinearProgressIndicator(value: fraction)),
                      const SizedBox(width: 5),
                      Text('${(100 * fraction).round()}%'),
                    ],
                  ),
                );
              },
            ),
            onTap: () =>
                openText(c, v['ref'] as String, index: v['index'] as int),
          ),
        const SizedBox(height: 20),
        section(t.daily),
        const SizedBox(height: 8),
        asyncBody(
          ref.watch(calendar),
          (items) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              for (final x in items)
                Expanded(
                  child: InkWell(
                    onTap: () => openText(c, calendarReference(x)),
                    child: panel(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(bilingual(x['title'], he(c))),
                          Text(
                            bilingual(x['displayValue'], he(c)),
                            style: serif,
                          ),
                          if (x['heRef'] is String ||
                              x['title']['en'] == 'Daf Yomi')
                            Text(
                              x['title']['en'] == 'Daf Yomi'
                                  ? t.babylonianTalmud
                                  : (he(c) ? x['heRef'] : x['ref']) as String,
                              maxLines: 2,
                            ),
                        ],
                      ),
                      color: x['title']['en'] == 'Daf Yomi'
                          ? const Color(0xffe3e8ee)
                          : const Color(0xffeae2d0),
                    ),
                  ),
                ),
            ],
          ),
          () => ref.invalidate(calendar),
        ),
        section(t.discover, t.allTopics, () => change(1)),
        Wrap(
          spacing: 7,
          children: [
            for (final x in featuredTopics)
              ActionChip(
                label: Text(he(c) ? x.$2 : x.$3),
                onPressed: () => push(c, _Topic(slug: x.$1)),
              ),
          ],
        ),
        TextButton.icon(
          onPressed: () => jump(c, choose: true),
          icon: const Icon(Icons.library_books),
          label: Text(t.browse),
        ),
      ],
    );
  }
}

String recordTitle(BuildContext c, Json r) =>
    '${he(c) ? r['he'] ?? r['ref'] : r['ref']}';
String dateLabel(BuildContext c, Json r) {
  final date = DateTime.fromMillisecondsSinceEpoch(r['time'] as int);
  return DateUtils.isSameDay(date, DateTime.now())
      ? c.t.sameDay
      : MaterialLocalizations.of(c).formatShortDate(date);
}
