<img src="assets/icon.svg" width="64" height="64" alt="">

# sefaria-flutter

A Hebrew-first Flutter reader for Sefaria's public library. Tap a text segment
or **מפרשים** to read its linked commentary from Sefaria (requires internet).
The language button switches the interface between Hebrew and English.
Translations live in `lib/i18n`; run `dart run slang` after editing them.
Browse the catalog by category,
filter titles in English or Hebrew, and read a section in either language or
bilingually (Hebrew followed by English).

Run `flutter pub get`, then `flutter run -d linux` or `flutter run -d chrome`.
Android and iOS runners are also included. Use `flutter test` and
`flutter analyze` to check the client.

The app reads the catalog and texts from `www.sefaria.org` using `/api/index`
and `/api/texts/{reference}`. Riverpod manages requests and saved passages;
Flutter Hooks manages screen state. **Save** stores the current section on the
device using Sembast (IndexedDB on web). Open it from **Saved** without fetching
it again. Browsing the catalog and opening unsaved sections require a connection.
Saved passages are local to the device and do not sync to a Sefaria account.
