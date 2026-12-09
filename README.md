<img src="assets/icon.svg" width="64" height="64" alt="">

# sefaria-flutter

[Open the web app](https://nrbnlulu.github.io/sefaria-flutter/) ·
[Download the Android APK](https://github.com/nrbnlulu/sefaria-flutter/releases/latest)

A Hebrew-first Flutter reader for Sefaria's public library. Tap a text segment
or **מפרשים** to read its linked commentary from Sefaria (requires internet).
The language button switches the interface between Hebrew and English.
Translations live in `lib/i18n`; run `dart run slang` after editing them.

- **ספרייה**: resume at your last segment, open today's parashah or daf, or jump to a book and chapter.
- **נושאים**: browse sources, subtopics, related topics, and public source sheets.
- **חיפוש**: search Sefaria's texts, books, authors, commentaries, topics, and sheets. Browse an author's works or follow them from their profile; followed authors appear under **שמורים**. In the reader, search the current section or the whole book.
- **שמורים**: keep offline passages and commentary excerpts, organize bookmarks into collections, write notes, and revisit reading history.
- **התקדמות**: track completed sections, weekly activity, and study streaks, or start a 365-day Tanakh plan.

Select text in the reader to add a private note, highlight it, open commentary,
copy it, or use your device's share menu. Notes support four highlight colors,
collections, editing/deletion, search, grouping by book/date/collection, and
plain-text export. The reader's notes button filters to the current book.
There is no חברותא sharing or synchronization.

Use **מראה** on the library screen, or the reader's display settings, to choose
System, Light, or Dark. The choice is saved locally and applies throughout the
app. Accented biblical Hebrew uses bundled Noto Serif Hebrew so cantillation
and vowel points are shaped together on web and native platforms; headings
retain Frank Ruhl Libre.

Run `flutter pub get`, then `flutter run -d linux` or `flutter run -d chrome`.
Android and iOS runners are also included. Use `flutter test` and
`flutter analyze` to check the client.

Pushes to `master` deploy the web build to GitHub Pages. To publish an Android
APK, bump both the version and build number in `pubspec.yaml`, then push a
matching tag (such as `v0.1.0`). The workflow signs the APK with the repository's
`ANDROID_RELEASE_KEYSTORE_BASE64` and `ANDROID_RELEASE_KEYSTORE_PASSWORD`
Actions secrets and attaches it to the release.

The app reads public content directly from Sefaria. Riverpod manages requests
and local state; Flutter Hooks manages screen interactions. Bookmarks, notes,
history, progress, and preferences are stored on the device using Sembast
(IndexedDB on web). No account or sync service is used. Downloaded sections,
saved excerpts, notes, and progress work offline. Searching Sefaria, browsing
topics, and loading new texts or commentary require a connection.
