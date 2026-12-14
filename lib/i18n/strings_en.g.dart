///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'strings.g.dart';

// Path: <root>
class TranslationsEn with BaseTranslations<AppLocale, Translations> implements Translations {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsEn({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key);

	late final TranslationsEn _root = this; // ignore: unused_field

	@override 
	TranslationsEn $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsEn(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$tracker$en tracker = _Translations$tracker$en._(_root);
	@override String passagesRead({required Object read, required Object total}) => '${read} of ${total} passages read';
	@override String get markThrough => 'Mark up to here';
	@override String get automatic => 'Scroll tracking';
	@override String get readingMap => 'Reading map';
	@override String readTimes({required Object count}) => 'Read ×${count}';
	@override String get firstReading => 'First reading';
	@override String get skimmed => 'Skimmed — not counted';
	@override String bookReadingTotal({required Object sources, required Object passes}) => 'Book: ${sources} sources read · ${passes} readings';
	@override String lastReading({required Object date}) => 'Last read: ${date}';
	@override String get readAgain => 'Read again';
	@override String get startHere => 'Start here';
	@override String nextUnread({required Object source}) => 'Continue from unread source ${source}';
	@override String skippedSources({required Object sources, required Object target}) => 'Skipped ${sources} when jumping to ${target}';
	@override String get fillGap => 'Fill gap';
	@override String get resetReading => 'Reset';
	@override String resetReadingPrompt({required Object section}) => 'Clear reading progress and reread counts for ${section}?';
	@override String readingCompleted({required Object source}) => 'Section ${source} read';
	@override String rereadCompleted({required Object source, required Object time}) => 'Read section ${source} again · ${time}';
	@override String get readingSecondTime => 'second reading';
	@override String get readingThirdTime => 'third reading';
	@override String readingNthTime({required Object count}) => 'reading no. ${count}';
	@override String readingBatchCompleted({required Object count}) => '${count} sections marked as read';
	@override String get showReadingHorizon => 'Show reading focus line';
	@override String get hideReadingHorizon => 'Hide reading focus line';
	@override String readingLineNumber({required Object line}) => 'Line ${line}';
	@override String get manual => 'Manual';
	@override String currentPassage({required Object verse}) => 'At passage ${verse}';
	@override String togglePassageRead({required Object verse, required Object state}) => 'Passage ${verse}: ${state}. Tap to toggle';
	@override String get passageRead => 'Read';
	@override String get passageUnread => 'Unread';
	@override String get markerHint => 'Scroll to follow the first word of each line, or tap the margin to mark read or unread';
	@override String get app => 'Sefaria Reader';
	@override String get library => 'Library';
	@override String get saved => 'Saved';
	@override String get room => 'The reading room';
	@override String get beginning => 'In the beginning';
	@override String get genesis => 'Read Genesis 1';
	@override String get explore => 'Explore the library';
	@override String get savedPassages => 'Saved passages';
	@override String get search => 'Find a title in Hebrew or English';
	@override String get clear => 'Clear search';
	@override String get all => 'All texts';
	@override String get offline => 'Available on this device, even offline.';
	@override String get noTitles => 'No matching titles.';
	@override String get libraryError => 'The library could not be loaded.';
	@override String get saveHint => 'Open a passage and tap Save to keep a copy here.';
	@override String get savedError => 'Saved passages could not be loaded.';
	@override String get retry => 'Retry';
	@override String get save => 'Save';
	@override String get isSaved => 'Saved';
	@override String get saveError => 'Could not update the offline copy.';
	@override String get both => 'Bilingual';
	@override String get hebrew => 'Hebrew';
	@override String get english => 'English';
	@override String get missing => 'No text available in this language.';
	@override String get source => 'Source: Sefaria';
	@override String get previous => 'Previous section';
	@override String get next => 'Next section';
	@override String get openError => 'Could not open this passage.';
	@override String get commentaries => 'Commentaries';
	@override String get noComments => 'No commentary was found for this source.';
	@override String get linksError => 'Could not load commentaries. Check your internet connection.';
	@override String get locale => 'Interface language';
	@override String get reading => 'Reading';
	@override String get commentHint => 'Tap a segment to read its commentaries.';
	@override String get topics => 'Topics';
	@override String get progress => 'Progress';
	@override String get find => 'Search';
	@override String get jump => 'Go to';
	@override String get librarySearch => 'Search the whole library…';
	@override String get resume => 'Continue learning';
	@override String get allProgress => 'All progress';
	@override String get daily => 'Study today';
	@override String get discover => 'Explore topics';
	@override String get allTopics => 'All topics';
	@override String get morning => 'Good morning';
	@override String get afternoon => 'Good afternoon';
	@override String get evening => 'Good evening';
	@override String get start => 'Start reading';
	@override String get continueReading => 'Continue';
	@override String get chapter => 'Chapter';
	@override String get chapters => 'chapters';
	@override String get verse => 'Segment';
	@override String get recent => 'Recent';
	@override String get chooseBook => 'Change book';
	@override String get chooseChapter => 'Choose a chapter';
	@override String get readLabel => 'Read';
	@override String get stopped => 'Last position';
	@override String get openLabel => 'Open';
	@override String get texts => 'Texts';
	@override String get sheets => 'Source sheets';
	@override String get sources => 'Sources';
	@override String get subtopics => 'Subtopics';
	@override String get relatedTopics => 'Related topics';
	@override String get noResults => 'No results found.';
	@override String get loadError => 'Could not load this content.';
	@override String get filter => 'Filters';
	@override String get relevance => 'Relevance';
	@override String get chronological => 'Chronological';
	@override String get forms => 'Include word forms';
	@override String get phrase => 'Source of the phrase';
	@override String get more => 'More';
	@override String get inChapter => 'In chapter';
	@override String get inBook => 'Whole book';
	@override String get includeEn => 'Include translation';
	@override String get close => 'Close';
	@override String get settings => 'Reading options';
	@override String get translations => 'Translations';
	@override String get linked => 'Linked sources';
	@override String get alongside => 'Open alongside text';
	@override String get bookmarks => 'Bookmarks';
	@override String get notes => 'My notes';
	@override String get history => 'History';
	@override String get collection => 'Collection';
	@override String get newCollection => 'New collection';
	@override String get note => 'Personal note';
	@override String get remove => 'Remove';
	@override String get edit => 'Edit';
	@override String get allItems => 'All';
	@override String get empty => 'Nothing here yet.';
	@override String get streak => 'Study streak';
	@override String get days => 'days';
	@override String get week => 'This week';
	@override String get autoRead => 'Mark passages read while scrolling';
	@override String get markRead => 'Mark as read';
	@override String get startPlan => 'Start plan: Tanakh in a year';
	@override String get plan => 'Tanakh in a year';
	@override String get planDayLabel => 'Plan day';
	@override String get finishIn => 'Days to finish at this week’s pace';
	@override String get cancel => 'Cancel';
	@override String get matches => 'Matches';
	@override String get bookmarkSource => 'Bookmark source';
	@override String get local => 'Stored on this device only';
	@override String get browse => 'Browse books';
	@override String get size => 'Text size';
	@override String get chapterRef => 'Chapter or reference';
	@override String get firstStudy => 'Your study starts here';
	@override String get sourceText => 'Source text';
	@override String get endPlan => 'End plan';
	@override String get activity => 'Weekly activity';
	@override String get moreAuthors => 'All commentators';
	@override String get noRead => 'Completed chapters will appear here.';
	@override String get choose => 'Choose';
	@override String get sameDay => 'Today';
	@override String get babylonianTalmud => 'Babylonian Talmud';
	@override String get findBook => 'Browse by book or author';
	@override String get bookTitle => 'Search by book or author';
	@override String get books => 'Books';
	@override String get authors => 'Authors';
	@override String get author => 'Author';
	@override String get byAuthor => 'By author';
	@override String get byTitle => 'By title';
	@override String get periods => 'All periods';
	@override String get tannaim => 'Tannaim';
	@override String get amoraim => 'Amoraim';
	@override String get geonim => 'Geonim';
	@override String get rishonim => 'Rishonim';
	@override String get acharonim => 'Acharonim';
	@override String get modernEra => 'Modern era';
	@override String get unknownPeriod => 'Unknown period';
	@override String get loading => 'Loading…';
	@override String get searchCommentator => 'Find a commentator — name, book or author';
	@override String get myCommentators => 'My commentators';
	@override String get mineShort => 'Mine:';
	@override String get previousCommentator => 'Previous commentator';
	@override String get nextCommentator => 'Next commentator';
	@override String commentatorPosition({required Object position, required Object total}) => '${position} of ${total}';
	@override String commentatorsOn({required Object count}) => '${count} commentators on';
	@override String get currentCommentator => 'Reading';
	@override String get readingLine => 'Reading line';
	@override String commentatorOn({required Object author, required Object source}) => '${author} on ${source}';
	@override String noCommentOnVerse({required Object author, required Object verse}) => '${author} has no commentary on passage ${verse}.';
	@override String nextCommentOnVerse({required Object verse}) => 'Their next commentary: passage ${verse}';
	@override String get noLaterComment => 'No later commentary by this author in this chapter.';
	@override String get checkingCommentary => 'Checking for the next commentary…';
	@override String get rishonimSpan => '11th–15th centuries';
	@override String get acharonimSpan => '16th–18th centuries';
	@override String get modernSpan => '19th–20th centuries';
	@override String get pinCommentator => 'Add to my commentators';
	@override String get unpinCommentator => 'Remove from my commentators';
	@override String get pinCommentatorHint => 'Tap Edit to choose your commentators.';
	@override String get editCommentatorHint => 'Star the commentators you want to pin.';
	@override String get noCommentatorMatches => 'No commentator with this name on this passage. Try searching the library.';
	@override String get searchTargum => 'Find a translation';
	@override String get myTargums => 'My translations';
	@override String get previousTargum => 'Previous translation';
	@override String get nextTargum => 'Next translation';
	@override String targumsOn({required Object count}) => '${count} translations on';
	@override String get noTargums => 'No translations on this passage.';
	@override String noTargumOnVerse({required Object author, required Object verse}) => '${author} has no translation on passage ${verse}.';
	@override String nextTargumOnVerse({required Object verse}) => 'Next available translation: passage ${verse}';
	@override String get noLaterTargum => 'This translation has no later text in this chapter.';
	@override String get checkingTargum => 'Checking for the next passage in this translation…';
	@override String get pinTargum => 'Add to my translations';
	@override String get unpinTargum => 'Remove from my translations';
	@override String get pinTargumHint => 'Tap Edit to choose your translations.';
	@override String get editTargumHint => 'Star the translations you want to pin.';
	@override String get readerMenu => 'Reading actions';
	@override String get resizeCompanion => 'Resize study pane';
	@override String get companionPeek => 'Collapse to one line';
	@override String get companionHalf => 'Half screen';
	@override String get companionFull => 'Nearly full screen';
	@override String get pinCompanion => 'Pin to this passage';
	@override String get unpinCompanion => 'Follow the current passage';
	@override String companionLocked({required Object locked, required Object current}) => 'Pinned to ${locked} · Go to ${current}';
	@override String get done => 'Done';
	@override String get selectionNote => 'Note';
	@override String get appearance => 'Appearance';
	@override String get systemTheme => 'System';
	@override String get lightTheme => 'Light';
	@override String get darkTheme => 'Dark';
	@override String get newNote => 'New note';
	@override String get myNotes => 'My notes';
	@override String get yourNote => 'Your note';
	@override String get saveNote => 'Save note';
	@override String get highlight => 'Highlight';
	@override String get highlightColor => 'Highlight color';
	@override String get gold => 'Gold';
	@override String get blue => 'Blue';
	@override String get green => 'Green';
	@override String get pink => 'Pink';
	@override String get copyText => 'Copy';
	@override String get shareText => 'Share';
	@override String get cancelSelection => 'Cancel selection';
	@override String selectedWords({required Object count, required Object source}) => '${count} words selected · ${source}';
	@override String get byBook => 'By book';
	@override String get byDate => 'By date';
	@override String get byCollection => 'By collection';
	@override String get exportNotes => 'Export all notes';
	@override String get allColors => 'All colors';
	@override String get noCollection => 'No collection';
	@override String get showAll => 'Show all';
	@override String get searchTexts => 'Search texts';
	@override String searchForText({required Object query}) => 'Search all texts for “${query}”';
	@override String authorTopic({required Object name}) => 'Topic: ${name}';
	@override String get inReading => 'Reading';
	@override String get followAuthor => 'Follow author';
	@override String get unfollowAuthor => 'Unfollow author';
	@override String get searchAuthorWorks => 'Search this author’s works…';
	@override String get allBooks => 'All books';
	@override String get showLess => 'Show less';
	@override String get jumpShort => 'Go to';
	@override String get todayDaf => 'Today’s daf';
	@override String resumeAt({required Object segment, required Object date}) => 'Stopped at segment ${segment} · ${date}';
	@override String chaptersCompleted({required Object done, required Object total, required Object percent}) => '${done} of ${total} chapters · ${percent}';
}

// Path: tracker
class _Translations$tracker$en implements Translations$tracker$he {
	_Translations$tracker$en._(this._root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get inline => 'Inline commentary';
	@override String get weekShort => 'Shnayim Mikra';
	@override String get weekTitle => 'Shnayim Mikra Ve’echad Targum';
	@override String inlineProgress({required Object verses, required Object comments}) => '${verses} verses · ${comments} commentaries read';
	@override String get everyVerse => 'Under every verse:';
	@override String get addAll => '+ Add commentator';
	@override String get addOne => '+ Commentator for this verse';
	@override String remove({required Object name}) => 'Remove ${name}';
	@override String get fold => 'Fold';
	@override String get open => 'Open';
	@override String get folded => 'Folded — not counted';
	@override String verse({required Object verse}) => 'Verse ${verse}';
	@override String opening({required Object phrase}) => 'Opening words: ${phrase}';
	@override String get scripture => 'Scripture';
	@override String get first => 'First reading';
	@override String get second => 'Second reading';
	@override String get attached => 'Alongside the verse';
	@override String get withTranslation => 'With the Targum';
	@override String get one => 'The “one”:';
	@override String get onkelos => 'Onkelos';
	@override String get onkelosTitle => 'Targum Onkelos';
	@override String get withRashi => 'Onkelos + Rashi';
	@override String portion({required Object name, required Object days}) => '${name} · ${days} days until Shabbat';
	@override String shabbat({required Object name}) => '${name} · Shabbat today';
	@override List<String> get aliyot => [
		'Rishon',
		'Sheni',
		'Shlishi',
		'Revi’i',
		'Chamishi',
		'Shishi',
		'Shevi’i',
		'Maftir',
	];
	@override String aliyahProgress({required Object aliyah, required Object done, required Object total}) => '${aliyah} · ${done} of ${total} verses complete';
	@override String unitsRead({required Object done, required Object total}) => '${done} of ${total} read';
	@override String get complete => 'Complete';
	@override String inlineDone({required Object verse}) => 'Verse ${verse} complete';
	@override String weeklyDone({required Object verse}) => 'Verse ${verse} — two and one';
	@override String at({required Object name, required Object verse}) => '${name} · ${verse}';
	@override String get manual => 'Manual tracking';
	@override String mark({required Object name}) => 'Mark as read: ${name}';
	@override String unmark({required Object name}) => 'Unmark reading: ${name}';
	@override String placeholder({required Object name, required Object verse}) => '[${name} on verse ${verse}]';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsEn {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'tracker.inline' => 'Inline commentary',
			'tracker.weekShort' => 'Shnayim Mikra',
			'tracker.weekTitle' => 'Shnayim Mikra Ve’echad Targum',
			'tracker.inlineProgress' => ({required Object verses, required Object comments}) => '${verses} verses · ${comments} commentaries read',
			'tracker.everyVerse' => 'Under every verse:',
			'tracker.addAll' => '+ Add commentator',
			'tracker.addOne' => '+ Commentator for this verse',
			'tracker.remove' => ({required Object name}) => 'Remove ${name}',
			'tracker.fold' => 'Fold',
			'tracker.open' => 'Open',
			'tracker.folded' => 'Folded — not counted',
			'tracker.verse' => ({required Object verse}) => 'Verse ${verse}',
			'tracker.opening' => ({required Object phrase}) => 'Opening words: ${phrase}',
			'tracker.scripture' => 'Scripture',
			'tracker.first' => 'First reading',
			'tracker.second' => 'Second reading',
			'tracker.attached' => 'Alongside the verse',
			'tracker.withTranslation' => 'With the Targum',
			'tracker.one' => 'The “one”:',
			'tracker.onkelos' => 'Onkelos',
			'tracker.onkelosTitle' => 'Targum Onkelos',
			'tracker.withRashi' => 'Onkelos + Rashi',
			'tracker.portion' => ({required Object name, required Object days}) => '${name} · ${days} days until Shabbat',
			'tracker.shabbat' => ({required Object name}) => '${name} · Shabbat today',
			'tracker.aliyot.0' => 'Rishon',
			'tracker.aliyot.1' => 'Sheni',
			'tracker.aliyot.2' => 'Shlishi',
			'tracker.aliyot.3' => 'Revi’i',
			'tracker.aliyot.4' => 'Chamishi',
			'tracker.aliyot.5' => 'Shishi',
			'tracker.aliyot.6' => 'Shevi’i',
			'tracker.aliyot.7' => 'Maftir',
			'tracker.aliyahProgress' => ({required Object aliyah, required Object done, required Object total}) => '${aliyah} · ${done} of ${total} verses complete',
			'tracker.unitsRead' => ({required Object done, required Object total}) => '${done} of ${total} read',
			'tracker.complete' => 'Complete',
			'tracker.inlineDone' => ({required Object verse}) => 'Verse ${verse} complete',
			'tracker.weeklyDone' => ({required Object verse}) => 'Verse ${verse} — two and one',
			'tracker.at' => ({required Object name, required Object verse}) => '${name} · ${verse}',
			'tracker.manual' => 'Manual tracking',
			'tracker.mark' => ({required Object name}) => 'Mark as read: ${name}',
			'tracker.unmark' => ({required Object name}) => 'Unmark reading: ${name}',
			'tracker.placeholder' => ({required Object name, required Object verse}) => '[${name} on verse ${verse}]',
			'passagesRead' => ({required Object read, required Object total}) => '${read} of ${total} passages read',
			'markThrough' => 'Mark up to here',
			'automatic' => 'Scroll tracking',
			'readingMap' => 'Reading map',
			'readTimes' => ({required Object count}) => 'Read ×${count}',
			'firstReading' => 'First reading',
			'skimmed' => 'Skimmed — not counted',
			'bookReadingTotal' => ({required Object sources, required Object passes}) => 'Book: ${sources} sources read · ${passes} readings',
			'lastReading' => ({required Object date}) => 'Last read: ${date}',
			'readAgain' => 'Read again',
			'startHere' => 'Start here',
			'nextUnread' => ({required Object source}) => 'Continue from unread source ${source}',
			'skippedSources' => ({required Object sources, required Object target}) => 'Skipped ${sources} when jumping to ${target}',
			'fillGap' => 'Fill gap',
			'resetReading' => 'Reset',
			'resetReadingPrompt' => ({required Object section}) => 'Clear reading progress and reread counts for ${section}?',
			'readingCompleted' => ({required Object source}) => 'Section ${source} read',
			'rereadCompleted' => ({required Object source, required Object time}) => 'Read section ${source} again · ${time}',
			'readingSecondTime' => 'second reading',
			'readingThirdTime' => 'third reading',
			'readingNthTime' => ({required Object count}) => 'reading no. ${count}',
			'readingBatchCompleted' => ({required Object count}) => '${count} sections marked as read',
			'showReadingHorizon' => 'Show reading focus line',
			'hideReadingHorizon' => 'Hide reading focus line',
			'readingLineNumber' => ({required Object line}) => 'Line ${line}',
			'manual' => 'Manual',
			'currentPassage' => ({required Object verse}) => 'At passage ${verse}',
			'togglePassageRead' => ({required Object verse, required Object state}) => 'Passage ${verse}: ${state}. Tap to toggle',
			'passageRead' => 'Read',
			'passageUnread' => 'Unread',
			'markerHint' => 'Scroll to follow the first word of each line, or tap the margin to mark read or unread',
			'app' => 'Sefaria Reader',
			'library' => 'Library',
			'saved' => 'Saved',
			'room' => 'The reading room',
			'beginning' => 'In the beginning',
			'genesis' => 'Read Genesis 1',
			'explore' => 'Explore the library',
			'savedPassages' => 'Saved passages',
			'search' => 'Find a title in Hebrew or English',
			'clear' => 'Clear search',
			'all' => 'All texts',
			'offline' => 'Available on this device, even offline.',
			'noTitles' => 'No matching titles.',
			'libraryError' => 'The library could not be loaded.',
			'saveHint' => 'Open a passage and tap Save to keep a copy here.',
			'savedError' => 'Saved passages could not be loaded.',
			'retry' => 'Retry',
			'save' => 'Save',
			'isSaved' => 'Saved',
			'saveError' => 'Could not update the offline copy.',
			'both' => 'Bilingual',
			'hebrew' => 'Hebrew',
			'english' => 'English',
			'missing' => 'No text available in this language.',
			'source' => 'Source: Sefaria',
			'previous' => 'Previous section',
			'next' => 'Next section',
			'openError' => 'Could not open this passage.',
			'commentaries' => 'Commentaries',
			'noComments' => 'No commentary was found for this source.',
			'linksError' => 'Could not load commentaries. Check your internet connection.',
			'locale' => 'Interface language',
			'reading' => 'Reading',
			'commentHint' => 'Tap a segment to read its commentaries.',
			'topics' => 'Topics',
			'progress' => 'Progress',
			'find' => 'Search',
			'jump' => 'Go to',
			'librarySearch' => 'Search the whole library…',
			'resume' => 'Continue learning',
			'allProgress' => 'All progress',
			'daily' => 'Study today',
			'discover' => 'Explore topics',
			'allTopics' => 'All topics',
			'morning' => 'Good morning',
			'afternoon' => 'Good afternoon',
			'evening' => 'Good evening',
			'start' => 'Start reading',
			'continueReading' => 'Continue',
			'chapter' => 'Chapter',
			'chapters' => 'chapters',
			'verse' => 'Segment',
			'recent' => 'Recent',
			'chooseBook' => 'Change book',
			'chooseChapter' => 'Choose a chapter',
			'readLabel' => 'Read',
			'stopped' => 'Last position',
			'openLabel' => 'Open',
			'texts' => 'Texts',
			'sheets' => 'Source sheets',
			'sources' => 'Sources',
			'subtopics' => 'Subtopics',
			'relatedTopics' => 'Related topics',
			'noResults' => 'No results found.',
			'loadError' => 'Could not load this content.',
			'filter' => 'Filters',
			'relevance' => 'Relevance',
			'chronological' => 'Chronological',
			'forms' => 'Include word forms',
			'phrase' => 'Source of the phrase',
			'more' => 'More',
			'inChapter' => 'In chapter',
			'inBook' => 'Whole book',
			'includeEn' => 'Include translation',
			'close' => 'Close',
			'settings' => 'Reading options',
			'translations' => 'Translations',
			'linked' => 'Linked sources',
			'alongside' => 'Open alongside text',
			'bookmarks' => 'Bookmarks',
			'notes' => 'My notes',
			'history' => 'History',
			'collection' => 'Collection',
			'newCollection' => 'New collection',
			'note' => 'Personal note',
			'remove' => 'Remove',
			'edit' => 'Edit',
			'allItems' => 'All',
			'empty' => 'Nothing here yet.',
			'streak' => 'Study streak',
			'days' => 'days',
			'week' => 'This week',
			'autoRead' => 'Mark passages read while scrolling',
			'markRead' => 'Mark as read',
			'startPlan' => 'Start plan: Tanakh in a year',
			'plan' => 'Tanakh in a year',
			'planDayLabel' => 'Plan day',
			'finishIn' => 'Days to finish at this week’s pace',
			'cancel' => 'Cancel',
			'matches' => 'Matches',
			'bookmarkSource' => 'Bookmark source',
			'local' => 'Stored on this device only',
			'browse' => 'Browse books',
			'size' => 'Text size',
			'chapterRef' => 'Chapter or reference',
			'firstStudy' => 'Your study starts here',
			'sourceText' => 'Source text',
			'endPlan' => 'End plan',
			'activity' => 'Weekly activity',
			'moreAuthors' => 'All commentators',
			'noRead' => 'Completed chapters will appear here.',
			'choose' => 'Choose',
			'sameDay' => 'Today',
			'babylonianTalmud' => 'Babylonian Talmud',
			'findBook' => 'Browse by book or author',
			'bookTitle' => 'Search by book or author',
			'books' => 'Books',
			'authors' => 'Authors',
			'author' => 'Author',
			'byAuthor' => 'By author',
			'byTitle' => 'By title',
			'periods' => 'All periods',
			'tannaim' => 'Tannaim',
			'amoraim' => 'Amoraim',
			'geonim' => 'Geonim',
			'rishonim' => 'Rishonim',
			'acharonim' => 'Acharonim',
			'modernEra' => 'Modern era',
			'unknownPeriod' => 'Unknown period',
			'loading' => 'Loading…',
			'searchCommentator' => 'Find a commentator — name, book or author',
			'myCommentators' => 'My commentators',
			'mineShort' => 'Mine:',
			'previousCommentator' => 'Previous commentator',
			'nextCommentator' => 'Next commentator',
			'commentatorPosition' => ({required Object position, required Object total}) => '${position} of ${total}',
			'commentatorsOn' => ({required Object count}) => '${count} commentators on',
			'currentCommentator' => 'Reading',
			'readingLine' => 'Reading line',
			'commentatorOn' => ({required Object author, required Object source}) => '${author} on ${source}',
			'noCommentOnVerse' => ({required Object author, required Object verse}) => '${author} has no commentary on passage ${verse}.',
			'nextCommentOnVerse' => ({required Object verse}) => 'Their next commentary: passage ${verse}',
			'noLaterComment' => 'No later commentary by this author in this chapter.',
			'checkingCommentary' => 'Checking for the next commentary…',
			'rishonimSpan' => '11th–15th centuries',
			'acharonimSpan' => '16th–18th centuries',
			'modernSpan' => '19th–20th centuries',
			'pinCommentator' => 'Add to my commentators',
			'unpinCommentator' => 'Remove from my commentators',
			'pinCommentatorHint' => 'Tap Edit to choose your commentators.',
			'editCommentatorHint' => 'Star the commentators you want to pin.',
			'noCommentatorMatches' => 'No commentator with this name on this passage. Try searching the library.',
			'searchTargum' => 'Find a translation',
			'myTargums' => 'My translations',
			'previousTargum' => 'Previous translation',
			'nextTargum' => 'Next translation',
			'targumsOn' => ({required Object count}) => '${count} translations on',
			'noTargums' => 'No translations on this passage.',
			'noTargumOnVerse' => ({required Object author, required Object verse}) => '${author} has no translation on passage ${verse}.',
			'nextTargumOnVerse' => ({required Object verse}) => 'Next available translation: passage ${verse}',
			'noLaterTargum' => 'This translation has no later text in this chapter.',
			'checkingTargum' => 'Checking for the next passage in this translation…',
			'pinTargum' => 'Add to my translations',
			'unpinTargum' => 'Remove from my translations',
			'pinTargumHint' => 'Tap Edit to choose your translations.',
			'editTargumHint' => 'Star the translations you want to pin.',
			'readerMenu' => 'Reading actions',
			'resizeCompanion' => 'Resize study pane',
			'companionPeek' => 'Collapse to one line',
			'companionHalf' => 'Half screen',
			'companionFull' => 'Nearly full screen',
			'pinCompanion' => 'Pin to this passage',
			'unpinCompanion' => 'Follow the current passage',
			'companionLocked' => ({required Object locked, required Object current}) => 'Pinned to ${locked} · Go to ${current}',
			'done' => 'Done',
			'selectionNote' => 'Note',
			'appearance' => 'Appearance',
			'systemTheme' => 'System',
			'lightTheme' => 'Light',
			'darkTheme' => 'Dark',
			'newNote' => 'New note',
			'myNotes' => 'My notes',
			'yourNote' => 'Your note',
			'saveNote' => 'Save note',
			'highlight' => 'Highlight',
			'highlightColor' => 'Highlight color',
			'gold' => 'Gold',
			'blue' => 'Blue',
			'green' => 'Green',
			'pink' => 'Pink',
			'copyText' => 'Copy',
			'shareText' => 'Share',
			'cancelSelection' => 'Cancel selection',
			'selectedWords' => ({required Object count, required Object source}) => '${count} words selected · ${source}',
			'byBook' => 'By book',
			'byDate' => 'By date',
			'byCollection' => 'By collection',
			'exportNotes' => 'Export all notes',
			'allColors' => 'All colors',
			'noCollection' => 'No collection',
			'showAll' => 'Show all',
			'searchTexts' => 'Search texts',
			'searchForText' => ({required Object query}) => 'Search all texts for “${query}”',
			'authorTopic' => ({required Object name}) => 'Topic: ${name}',
			'inReading' => 'Reading',
			'followAuthor' => 'Follow author',
			'unfollowAuthor' => 'Unfollow author',
			'searchAuthorWorks' => 'Search this author’s works…',
			'allBooks' => 'All books',
			'showLess' => 'Show less',
			'jumpShort' => 'Go to',
			'todayDaf' => 'Today’s daf',
			'resumeAt' => ({required Object segment, required Object date}) => 'Stopped at segment ${segment} · ${date}',
			'chaptersCompleted' => ({required Object done, required Object total, required Object percent}) => '${done} of ${total} chapters · ${percent}',
			_ => null,
		};
	}
}
