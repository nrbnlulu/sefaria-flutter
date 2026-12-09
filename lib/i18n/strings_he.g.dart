///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef TranslationsHe = Translations; // ignore: unused_element
class Translations with BaseTranslations<AppLocale, Translations> {
	/// Returns the current translations of the given [context].
	///
	/// Usage:
	/// final t = Translations.of(context);
	static Translations of(BuildContext context) => InheritedLocaleData.of<AppLocale, Translations>(context).translations;

	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	Translations({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.he,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <he>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final Translations _root = this; // ignore: unused_field

	Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => Translations(meta: meta ?? this.$meta);

	// Translations

	/// he: 'קורא ספריא'
	String get app => 'קורא ספריא';

	/// he: 'ספרייה'
	String get library => 'ספרייה';

	/// he: 'שמורים'
	String get saved => 'שמורים';

	/// he: 'בית המדרש'
	String get room => 'בית המדרש';

	/// he: 'בראשית'
	String get beginning => 'בראשית';

	/// he: 'לקריאת בראשית א׳'
	String get genesis => 'לקריאת בראשית א׳';

	/// he: 'אוצר הספרים'
	String get explore => 'אוצר הספרים';

	/// he: 'מקורות שמורים'
	String get savedPassages => 'מקורות שמורים';

	/// he: 'חיפוש כותר בעברית או באנגלית'
	String get search => 'חיפוש כותר בעברית או באנגלית';

	/// he: 'ניקוי החיפוש'
	String get clear => 'ניקוי החיפוש';

	/// he: 'כל הספרים'
	String get all => 'כל הספרים';

	/// he: 'זמינים במכשיר הזה גם ללא חיבור לאינטרנט.'
	String get offline => 'זמינים במכשיר הזה גם ללא חיבור לאינטרנט.';

	/// he: 'לא נמצאו כותרים מתאימים.'
	String get noTitles => 'לא נמצאו כותרים מתאימים.';

	/// he: 'לא ניתן לטעון את הספרייה.'
	String get libraryError => 'לא ניתן לטעון את הספרייה.';

	/// he: 'כדי לשמור מקור במכשיר, פתחו אותו ולחצו על ״שמירה״.'
	String get saveHint => 'כדי לשמור מקור במכשיר, פתחו אותו ולחצו על ״שמירה״.';

	/// he: 'לא ניתן לטעון את המקורות השמורים.'
	String get savedError => 'לא ניתן לטעון את המקורות השמורים.';

	/// he: 'ניסיון נוסף'
	String get retry => 'ניסיון נוסף';

	/// he: 'שמירה'
	String get save => 'שמירה';

	/// he: 'שמור'
	String get isSaved => 'שמור';

	/// he: 'לא ניתן לעדכן את העותק השמור.'
	String get saveError => 'לא ניתן לעדכן את העותק השמור.';

	/// he: 'דו־לשוני'
	String get both => 'דו־לשוני';

	/// he: 'עברית'
	String get hebrew => 'עברית';

	/// he: 'אנגלית'
	String get english => 'אנגלית';

	/// he: 'אין טקסט זמין בשפה זו.'
	String get missing => 'אין טקסט זמין בשפה זו.';

	/// he: 'מקור: ספריא'
	String get source => 'מקור: ספריא';

	/// he: 'הקטע הקודם'
	String get previous => 'הקטע הקודם';

	/// he: 'הקטע הבא'
	String get next => 'הקטע הבא';

	/// he: 'לא ניתן לפתוח את המקור.'
	String get openError => 'לא ניתן לפתוח את המקור.';

	/// he: 'מפרשים'
	String get commentaries => 'מפרשים';

	/// he: 'לא נמצאו פירושים למקור זה.'
	String get noComments => 'לא נמצאו פירושים למקור זה.';

	/// he: 'לא ניתן לטעון את הפירושים. יש לבדוק את החיבור לאינטרנט.'
	String get linksError => 'לא ניתן לטעון את הפירושים. יש לבדוק את החיבור לאינטרנט.';

	/// he: 'שפת הממשק'
	String get locale => 'שפת הממשק';

	/// he: 'קריאה'
	String get reading => 'קריאה';

	/// he: 'לחצו על קטע כדי לקרוא את המפרשים עליו.'
	String get commentHint => 'לחצו על קטע כדי לקרוא את המפרשים עליו.';
}

/// The flat map containing all translations for locale <he>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'app' => 'קורא ספריא',
			'library' => 'ספרייה',
			'saved' => 'שמורים',
			'room' => 'בית המדרש',
			'beginning' => 'בראשית',
			'genesis' => 'לקריאת בראשית א׳',
			'explore' => 'אוצר הספרים',
			'savedPassages' => 'מקורות שמורים',
			'search' => 'חיפוש כותר בעברית או באנגלית',
			'clear' => 'ניקוי החיפוש',
			'all' => 'כל הספרים',
			'offline' => 'זמינים במכשיר הזה גם ללא חיבור לאינטרנט.',
			'noTitles' => 'לא נמצאו כותרים מתאימים.',
			'libraryError' => 'לא ניתן לטעון את הספרייה.',
			'saveHint' => 'כדי לשמור מקור במכשיר, פתחו אותו ולחצו על ״שמירה״.',
			'savedError' => 'לא ניתן לטעון את המקורות השמורים.',
			'retry' => 'ניסיון נוסף',
			'save' => 'שמירה',
			'isSaved' => 'שמור',
			'saveError' => 'לא ניתן לעדכן את העותק השמור.',
			'both' => 'דו־לשוני',
			'hebrew' => 'עברית',
			'english' => 'אנגלית',
			'missing' => 'אין טקסט זמין בשפה זו.',
			'source' => 'מקור: ספריא',
			'previous' => 'הקטע הקודם',
			'next' => 'הקטע הבא',
			'openError' => 'לא ניתן לפתוח את המקור.',
			'commentaries' => 'מפרשים',
			'noComments' => 'לא נמצאו פירושים למקור זה.',
			'linksError' => 'לא ניתן לטעון את הפירושים. יש לבדוק את החיבור לאינטרנט.',
			'locale' => 'שפת הממשק',
			'reading' => 'קריאה',
			'commentHint' => 'לחצו על קטע כדי לקרוא את המפרשים עליו.',
			_ => null,
		};
	}
}
