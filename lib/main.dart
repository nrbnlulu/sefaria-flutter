import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:kosher_dart/kosher_dart.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:sembast/sembast.dart';
import 'package:share_plus/share_plus.dart';

import 'i18n/strings.g.dart';
import 'library.dart';
import 'study_data.dart';
part 'discovery.dart';
part 'book_lookup.dart';
part 'home.dart';
part 'reader.dart';
part 'personal.dart';
part 'notes.dart';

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
// Frank Ruhl Libre has vowels but no biblical accents (U+0591–U+05AF).
// Use one font for the entire pointed run so the web renderer never splits a
// base letter and its marks across fonts, losing their OpenType anchors.
String hebrewFont(String text) =>
    RegExp(r'[\u0591-\u05af\u05c4-\u05c5]').hasMatch(text)
    ? 'Noto Serif Hebrew'
    : 'Frank Ruhl Libre';
TextStyle sourceStyle(String text) =>
    serif.copyWith(fontFamily: hebrewFont(text));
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
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: ivory,
        indicatorColor: Colors.transparent,
        height: 80,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11,
            height: 1.25,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? navy : _homeMuted,
          ),
        ),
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
  const marks = [
    _HomeMark.library,
    _HomeMark.topics,
    _HomeMark.search,
    _HomeMark.saved,
    _HomeMark.progress,
  ];
  return DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: line)),
    ),
    child: Padding(
      padding: const EdgeInsets.only(top: 1),
      child: NavigationBar(
        selectedIndex: active,
        onDestinationSelected: select,
        destinations: [
          for (var i = 0; i < labels.length; i++)
            NavigationDestination(
              icon: _HomeIcon(
                marks[i],
                color: i == active ? navy : _homeMuted,
                size: 23,
              ),
              label: labels[i],
            ),
        ],
      ),
    ),
  );
}

class LibraryPage extends HookConsumerWidget {
  const LibraryPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(_destination);
    final select = ref.read(_destination.notifier).select;
    final booksFirst = useState(false);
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
      appBar: tab == 0 || tab == 2
          ? null
          : AppBar(
              title: Text(labels[tab]),
              actions: [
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
      bottomNavigationBar: _navigation(context, tab, (destination) {
        if (destination == 2 && tab != 2) booksFirst.value = false;
        select(destination);
      }),
      body: shell(switch (tab) {
        0 => SafeArea(
          bottom: false,
          child: _Home(
            change: (tab, {bool books = false}) {
              booksFirst.value = books;
              select(tab);
            },
          ),
        ),
        1 => const _Topics(),
        2 => SafeArea(
          bottom: false,
          child: _Search(booksFirst: booksFirst.value, cancel: () => select(0)),
        ),
        3 => const _Saved(),
        _ => const _Progress(),
      }),
    );
  }
}

String _greeting(BuildContext c) {
  final now = DateTime.now();
  final jewishDate = JewishDate.fromDateTime(now);
  final hebrew = he(c);
  final dateFormatter = HebrewDateFormatter()..hebrewFormat = hebrew;
  final day = number(c, jewishDate.getJewishDayOfMonth());
  final date =
      '$day ${hebrew ? 'ב' : ''}${dateFormatter.formatMonth(jewishDate)}';
  final t = c.t;
  return '${now.hour < 12
      ? t.morning
      : now.hour < 18
      ? t.afternoon
      : t.evening} · $date';
}

String recordTitle(BuildContext c, Json r) =>
    '${he(c) ? r['he'] ?? r['ref'] : r['ref']}';
String dateLabel(BuildContext c, Json r) {
  final date = DateTime.fromMillisecondsSinceEpoch(r['time'] as int);
  return DateUtils.isSameDay(date, DateTime.now())
      ? c.t.sameDay
      : MaterialLocalizations.of(c).formatShortDate(date);
}
