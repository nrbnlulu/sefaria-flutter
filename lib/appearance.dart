part of 'main.dart';

bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

final _darkPalette = {
  navy: const Color(0xffaac9ef),
  paper: const Color(0xff1b1a17),
  ivory: const Color(0xff25241f),
  line: const Color(0xff494438),
  amber: const Color(0xffe6bc78),
  ink: const Color(0xfff3eddf),
  _homeMuted: const Color(0xffbdb4a5),
  _warmTile: const Color(0xff383022),
  _coolTile: const Color(0xff293544),
  _progressTrack: const Color(0xff3b372f),
  const Color(0xffdce3ec): const Color(0xff303e50),
  const Color(0xffefe7d5): const Color(0xff383022),
  const Color(0xfff4dd98): const Color(0xff66501f),
  const Color(0xfff6ecd8): const Color(0xff4b3b22),
  const Color(0xffe5ede3): const Color(0xff2e4230),
  const Color(0xfff4e4e2): const Color(0xff4d3031),
};
Color _darkColor(Color light) => _darkPalette[light] ?? light;
Color tone(BuildContext c, Color light) =>
    isDark(c) ? _darkColor(light) : light;
Color actionColor(BuildContext c) => isDark(c) ? const Color(0xff345477) : navy;

ThemeMode _themeMode(List<Json> rows) {
  final mode = rows
      .where((r) => r['id'] == 'preference/theme')
      .firstOrNull?['mode'];
  return ThemeMode.values.where((v) => v.name == mode).firstOrNull ??
      ThemeMode.system;
}

ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  Color color(Color light) => dark ? _darkColor(light) : light;
  final primary = color(navy), surface = color(ivory), text = color(ink);
  final action = dark ? const Color(0xff345477) : navy;
  return ThemeData(
    brightness: brightness,
    fontFamily: 'Heebo',
    colorScheme: ColorScheme.fromSeed(seedColor: navy, brightness: brightness)
        .copyWith(
          primary: primary,
          onPrimary: dark ? paper : Colors.white,
          secondary: color(amber),
          surface: surface,
          onSurface: text,
          outline: color(line),
          surfaceContainerHighest: color(_progressTrack),
        ),
    scaffoldBackgroundColor: color(paper),
    appBarTheme: AppBarTheme(
      backgroundColor: color(paper),
      foregroundColor: text,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Frank Ruhl Libre',
        fontSize: 30,
        fontWeight: FontWeight.bold,
        color: text,
      ),
    ),
    dividerColor: color(line),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color(line)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: action,
        foregroundColor: Colors.white,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      height: 80,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          height: 1.25,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? primary
              : color(_homeMuted),
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surface,
      selectedColor: action,
      showCheckmark: false,
      shape: const StadiumBorder(),
      side: BorderSide(color: color(line)),
      labelStyle: TextStyle(color: text),
      secondaryLabelStyle: const TextStyle(color: Colors.white),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color(line)),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color(line)),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
    ),
    textSelectionTheme: TextSelectionThemeData(
      selectionColor: primary.withValues(alpha: .3),
      selectionHandleColor: primary,
      cursorColor: primary,
    ),
  );
}

class AppearanceButton extends StatelessWidget {
  const AppearanceButton({super.key});
  @override
  Widget build(BuildContext c) => IconButton(
    tooltip: c.t.appearance,
    icon: Icon(
      isDark(c) ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
    ),
    onPressed: () => showDialog<void>(
      context: c,
      builder: (ctx) => AlertDialog(
        title: Text(c.t.appearance),
        content: const AppearanceSettings(),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(c.t.close),
          ),
        ],
      ),
    ),
  );
}

class AppearanceSettings extends ConsumerWidget {
  const AppearanceSettings({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final mode = _themeMode(ref.watch(entries).value ?? []);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (value, label, icon) in [
          (ThemeMode.system, c.t.systemTheme, Icons.brightness_auto),
          (ThemeMode.light, c.t.lightTheme, Icons.light_mode_outlined),
          (ThemeMode.dark, c.t.darkTheme, Icons.dark_mode_outlined),
        ])
          ChoiceChip(
            label: Text(
              label,
              style: TextStyle(
                color: mode == value ? Colors.white : tone(c, ink),
              ),
            ),
            avatar: Icon(
              icon,
              size: 18,
              color: mode == value ? Colors.white : tone(c, ink),
            ),
            selected: mode == value,
            onSelected: (_) => writeLocal(
              c,
              ref,
              (db) => putEntry(db, 'preference', 'theme', {'mode': value.name}),
            ),
          ),
      ],
    );
  }
}
