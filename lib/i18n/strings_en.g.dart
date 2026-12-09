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
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsEn {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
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
			_ => null,
		};
	}
}
