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
	late final Translations$tracker$he tracker = Translations$tracker$he._(_root);

	/// he: '$read מתוך $total פסוקים נקראו'
	String passagesRead({required Object read, required Object total}) => '${read} מתוך ${total} פסוקים נקראו';

	/// he: 'סמן עד כאן'
	String get markThrough => 'סמן עד כאן';

	/// he: 'מעקב גלילה'
	String get automatic => 'מעקב גלילה';

	/// he: 'מפת קריאה'
	String get readingMap => 'מפת קריאה';

	/// he: 'נקרא ×$count'
	String readTimes({required Object count}) => 'נקרא ×${count}';

	/// he: 'קריאה ראשונה'
	String get firstReading => 'קריאה ראשונה';

	/// he: 'רפרוף — לא נספר'
	String get skimmed => 'רפרוף — לא נספר';

	/// he: 'בספר: $sources מקורות נקראו · $passes קריאות'
	String bookReadingTotal({required Object sources, required Object passes}) => 'בספר: ${sources} מקורות נקראו · ${passes} קריאות';

	/// he: 'קריאה אחרונה: $date'
	String lastReading({required Object date}) => 'קריאה אחרונה: ${date}';

	/// he: 'קרא שוב'
	String get readAgain => 'קרא שוב';

	/// he: 'התחל כאן'
	String get startHere => 'התחל כאן';

	/// he: 'המשך ממקור $source שטרם נקרא'
	String nextUnread({required Object source}) => 'המשך ממקור ${source} שטרם נקרא';

	/// he: 'דילגתם על $sources כשקפצתם ל־$target'
	String skippedSources({required Object sources, required Object target}) => 'דילגתם על ${sources} כשקפצתם ל־${target}';

	/// he: 'השלימו'
	String get fillGap => 'השלימו';

	/// he: 'איפוס'
	String get resetReading => 'איפוס';

	/// he: 'למחוק את התקדמות הקריאה ואת מספר הקריאות של $section?'
	String resetReadingPrompt({required Object section}) => 'למחוק את התקדמות הקריאה ואת מספר הקריאות של ${section}?';

	/// he: 'סעיף $source נקרא'
	String readingCompleted({required Object source}) => 'סעיף ${source} נקרא';

	/// he: 'חזרה על סעיף $source · $time'
	String rereadCompleted({required Object source, required Object time}) => 'חזרה על סעיף ${source} · ${time}';

	/// he: 'פעם שנייה'
	String get readingSecondTime => 'פעם שנייה';

	/// he: 'פעם שלישית'
	String get readingThirdTime => 'פעם שלישית';

	/// he: 'פעם $count'
	String readingNthTime({required Object count}) => 'פעם ${count}';

	/// he: '$count סעיפים סומנו כנקראו'
	String readingBatchCompleted({required Object count}) => '${count} סעיפים סומנו כנקראו';

	/// he: 'הצג קו מיקוד קריאה'
	String get showReadingHorizon => 'הצג קו מיקוד קריאה';

	/// he: 'הסתר קו מיקוד קריאה'
	String get hideReadingHorizon => 'הסתר קו מיקוד קריאה';

	/// he: 'שורה $line'
	String readingLineNumber({required Object line}) => 'שורה ${line}';

	/// he: 'ידני'
	String get manual => 'ידני';

	/// he: 'אתם בפסוק $verse'
	String currentPassage({required Object verse}) => 'אתם בפסוק ${verse}';

	/// he: 'פסוק $verse: $state. הקישו לשינוי'
	String togglePassageRead({required Object verse, required Object state}) => 'פסוק ${verse}: ${state}. הקישו לשינוי';

	/// he: 'נקרא'
	String get passageRead => 'נקרא';

	/// he: 'טרם נקרא'
	String get passageUnread => 'טרם נקרא';

	/// he: 'גללו למעקב אחר המילה הראשונה בשורה, או הקישו על הקו לסימון ידני'
	String get markerHint => 'גללו למעקב אחר המילה הראשונה בשורה, או הקישו על הקו לסימון ידני';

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

	/// he: 'נושאים'
	String get topics => 'נושאים';

	/// he: 'התקדמות'
	String get progress => 'התקדמות';

	/// he: 'חיפוש'
	String get find => 'חיפוש';

	/// he: 'קפוץ אל'
	String get jump => 'קפוץ אל';

	/// he: 'חיפוש בכל הספרייה…'
	String get librarySearch => 'חיפוש בכל הספרייה…';

	/// he: 'המשך ללמוד'
	String get resume => 'המשך ללמוד';

	/// he: 'כל ההתקדמות'
	String get allProgress => 'כל ההתקדמות';

	/// he: 'לימוד היום'
	String get daily => 'לימוד היום';

	/// he: 'נושאים לעיון'
	String get discover => 'נושאים לעיון';

	/// he: 'כל הנושאים'
	String get allTopics => 'כל הנושאים';

	/// he: 'בוקר טוב'
	String get morning => 'בוקר טוב';

	/// he: 'צהריים טובים'
	String get afternoon => 'צהריים טובים';

	/// he: 'ערב טוב'
	String get evening => 'ערב טוב';

	/// he: 'התחלת הלימוד'
	String get start => 'התחלת הלימוד';

	/// he: 'המשך'
	String get continueReading => 'המשך';

	/// he: 'פרק'
	String get chapter => 'פרק';

	/// he: 'פרקים'
	String get chapters => 'פרקים';

	/// he: 'קטע'
	String get verse => 'קטע';

	/// he: 'אחרונים'
	String get recent => 'אחרונים';

	/// he: 'החלף ספר'
	String get chooseBook => 'החלף ספר';

	/// he: 'בחרו פרק'
	String get chooseChapter => 'בחרו פרק';

	/// he: 'נקרא'
	String get readLabel => 'נקרא';

	/// he: 'כאן עצרת'
	String get stopped => 'כאן עצרת';

	/// he: 'פתיחה'
	String get openLabel => 'פתיחה';

	/// he: 'טקסטים'
	String get texts => 'טקסטים';

	/// he: 'דפי מקורות'
	String get sheets => 'דפי מקורות';

	/// he: 'מקורות'
	String get sources => 'מקורות';

	/// he: 'תת־נושאים'
	String get subtopics => 'תת־נושאים';

	/// he: 'נושאים קשורים'
	String get relatedTopics => 'נושאים קשורים';

	/// he: 'לא נמצאו תוצאות.'
	String get noResults => 'לא נמצאו תוצאות.';

	/// he: 'לא ניתן לטעון את הנתונים.'
	String get loadError => 'לא ניתן לטעון את הנתונים.';

	/// he: 'סינון'
	String get filter => 'סינון';

	/// he: 'רלוונטיות'
	String get relevance => 'רלוונטיות';

	/// he: 'סדר כרונולוגי'
	String get chronological => 'סדר כרונולוגי';

	/// he: 'כולל צורות דקדוקיות'
	String get forms => 'כולל צורות דקדוקיות';

	/// he: 'המקור של הביטוי'
	String get phrase => 'המקור של הביטוי';

	/// he: 'עוד'
	String get more => 'עוד';

	/// he: 'בפרק'
	String get inChapter => 'בפרק';

	/// he: 'בכל הספר'
	String get inBook => 'בכל הספר';

	/// he: 'גם בתרגום'
	String get includeEn => 'גם בתרגום';

	/// he: 'סגירה'
	String get close => 'סגירה';

	/// he: 'אפשרויות קריאה'
	String get settings => 'אפשרויות קריאה';

	/// he: 'תרגומים'
	String get translations => 'תרגומים';

	/// he: 'מקורות מקושרים'
	String get linked => 'מקורות מקושרים';

	/// he: 'פתח לצד הטקסט'
	String get alongside => 'פתח לצד הטקסט';

	/// he: 'סימניות'
	String get bookmarks => 'סימניות';

	/// he: 'הערות שלי'
	String get notes => 'הערות שלי';

	/// he: 'היסטוריה'
	String get history => 'היסטוריה';

	/// he: 'אוסף'
	String get collection => 'אוסף';

	/// he: 'אוסף חדש'
	String get newCollection => 'אוסף חדש';

	/// he: 'הערה אישית'
	String get note => 'הערה אישית';

	/// he: 'הסרה'
	String get remove => 'הסרה';

	/// he: 'עריכה'
	String get edit => 'עריכה';

	/// he: 'הכל'
	String get allItems => 'הכל';

	/// he: 'עדיין אין כאן פריטים.'
	String get empty => 'עדיין אין כאן פריטים.';

	/// he: 'רצף לימוד'
	String get streak => 'רצף לימוד';

	/// he: 'ימים'
	String get days => 'ימים';

	/// he: 'השבוע'
	String get week => 'השבוע';

	/// he: 'סימון אוטומטי של פסוקים בזמן גלילה'
	String get autoRead => 'סימון אוטומטי של פסוקים בזמן גלילה';

	/// he: 'סימון כנקרא'
	String get markRead => 'סימון כנקרא';

	/// he: 'התחל מסלול: תנ״ך בשנה'
	String get startPlan => 'התחל מסלול: תנ״ך בשנה';

	/// he: 'תנ״ך בשנה'
	String get plan => 'תנ״ך בשנה';

	/// he: 'יום במסלול'
	String get planDayLabel => 'יום במסלול';

	/// he: 'בקצב השבועי שלך, ימים לסיום'
	String get finishIn => 'בקצב השבועי שלך, ימים לסיום';

	/// he: 'ביטול'
	String get cancel => 'ביטול';

	/// he: 'התאמות'
	String get matches => 'התאמות';

	/// he: 'שמירת מקור'
	String get bookmarkSource => 'שמירת מקור';

	/// he: 'נשמר במכשיר בלבד'
	String get local => 'נשמר במכשיר בלבד';

	/// he: 'עיון בספרים'
	String get browse => 'עיון בספרים';

	/// he: 'גודל הכתב'
	String get size => 'גודל הכתב';

	/// he: 'פרק או מראה מקום'
	String get chapterRef => 'פרק או מראה מקום';

	/// he: 'המסע מתחיל כאן'
	String get firstStudy => 'המסע מתחיל כאן';

	/// he: 'טקסט המקור'
	String get sourceText => 'טקסט המקור';

	/// he: 'סיום המסלול'
	String get endPlan => 'סיום המסלול';

	/// he: 'פעילות השבוע'
	String get activity => 'פעילות השבוע';

	/// he: 'כל המפרשים'
	String get moreAuthors => 'כל המפרשים';

	/// he: 'פרקים שייקראו יופיעו כאן.'
	String get noRead => 'פרקים שייקראו יופיעו כאן.';

	/// he: 'בחירה'
	String get choose => 'בחירה';

	/// he: 'היום'
	String get sameDay => 'היום';

	/// he: 'תלמוד בבלי'
	String get babylonianTalmud => 'תלמוד בבלי';

	/// he: 'עיון לפי ספר או מחבר'
	String get findBook => 'עיון לפי ספר או מחבר';

	/// he: 'חיפוש ספר או מחבר'
	String get bookTitle => 'חיפוש ספר או מחבר';

	/// he: 'ספרים'
	String get books => 'ספרים';

	/// he: 'מחברים'
	String get authors => 'מחברים';

	/// he: 'מחבר'
	String get author => 'מחבר';

	/// he: 'לפי מחבר'
	String get byAuthor => 'לפי מחבר';

	/// he: 'לפי שם ספר'
	String get byTitle => 'לפי שם ספר';

	/// he: 'כל התקופות'
	String get periods => 'כל התקופות';

	/// he: 'תנאים'
	String get tannaim => 'תנאים';

	/// he: 'אמוראים'
	String get amoraim => 'אמוראים';

	/// he: 'גאונים'
	String get geonim => 'גאונים';

	/// he: 'ראשונים'
	String get rishonim => 'ראשונים';

	/// he: 'אחרונים'
	String get acharonim => 'אחרונים';

	/// he: 'העת החדשה'
	String get modernEra => 'העת החדשה';

	/// he: 'תקופה לא ידועה'
	String get unknownPeriod => 'תקופה לא ידועה';

	/// he: 'טוען…'
	String get loading => 'טוען…';

	/// he: 'חיפוש מפרש — שם, ספר או מחבר'
	String get searchCommentator => 'חיפוש מפרש — שם, ספר או מחבר';

	/// he: 'המפרשים שלי'
	String get myCommentators => 'המפרשים שלי';

	/// he: 'שלי:'
	String get mineShort => 'שלי:';

	/// he: 'המפרש הקודם'
	String get previousCommentator => 'המפרש הקודם';

	/// he: 'המפרש הבא'
	String get nextCommentator => 'המפרש הבא';

	/// he: '$position מתוך $total'
	String commentatorPosition({required Object position, required Object total}) => '${position} מתוך ${total}';

	/// he: '$count מפרשים על'
	String commentatorsOn({required Object count}) => '${count} מפרשים על';

	/// he: 'פתוח'
	String get currentCommentator => 'פתוח';

	/// he: 'קו הקריאה'
	String get readingLine => 'קו הקריאה';

	/// he: '$author על $source'
	String commentatorOn({required Object author, required Object source}) => '${author} על ${source}';

	/// he: 'ל$author אין פירוש על פסוק $verse.'
	String noCommentOnVerse({required Object author, required Object verse}) => 'ל${author} אין פירוש על פסוק ${verse}.';

	/// he: 'הפירוש הבא שלו: פסוק $verse'
	String nextCommentOnVerse({required Object verse}) => 'הפירוש הבא שלו: פסוק ${verse}';

	/// he: 'אין פירוש נוסף שלו בפרק זה.'
	String get noLaterComment => 'אין פירוש נוסף שלו בפרק זה.';

	/// he: 'בודק היכן נמצא הפירוש הבא…'
	String get checkingCommentary => 'בודק היכן נמצא הפירוש הבא…';

	/// he: 'המאות ה־11–15'
	String get rishonimSpan => 'המאות ה־11–15';

	/// he: 'המאות ה־16–18'
	String get acharonimSpan => 'המאות ה־16–18';

	/// he: 'המאות ה־19–20'
	String get modernSpan => 'המאות ה־19–20';

	/// he: 'הוסף למפרשים שלי'
	String get pinCommentator => 'הוסף למפרשים שלי';

	/// he: 'הסר מהמפרשים שלי'
	String get unpinCommentator => 'הסר מהמפרשים שלי';

	/// he: 'לחצו על עריכה כדי לבחור את המפרשים שלכם.'
	String get pinCommentatorHint => 'לחצו על עריכה כדי לבחור את המפרשים שלכם.';

	/// he: 'סמנו כוכב ליד המפרשים שתרצו להצמיד.'
	String get editCommentatorHint => 'סמנו כוכב ליד המפרשים שתרצו להצמיד.';

	/// he: 'אין מפרש בשם הזה על הפסוק. נסו לחפש בכל הספרייה.'
	String get noCommentatorMatches => 'אין מפרש בשם הזה על הפסוק. נסו לחפש בכל הספרייה.';

	/// he: 'חיפוש תרגום'
	String get searchTargum => 'חיפוש תרגום';

	/// he: 'התרגומים שלי'
	String get myTargums => 'התרגומים שלי';

	/// he: 'התרגום הקודם'
	String get previousTargum => 'התרגום הקודם';

	/// he: 'התרגום הבא'
	String get nextTargum => 'התרגום הבא';

	/// he: '$count תרגומים על'
	String targumsOn({required Object count}) => '${count} תרגומים על';

	/// he: 'אין תרגומים על הקטע הזה.'
	String get noTargums => 'אין תרגומים על הקטע הזה.';

	/// he: 'אין טקסט של $author בפסוק $verse.'
	String noTargumOnVerse({required Object author, required Object verse}) => 'אין טקסט של ${author} בפסוק ${verse}.';

	/// he: 'התרגום הבא מופיע בפסוק $verse.'
	String nextTargumOnVerse({required Object verse}) => 'התרגום הבא מופיע בפסוק ${verse}.';

	/// he: 'אין טקסט נוסף בתרגום הזה בהמשך הפרק.'
	String get noLaterTargum => 'אין טקסט נוסף בתרגום הזה בהמשך הפרק.';

	/// he: 'מחפש את הפסוק הבא בתרגום…'
	String get checkingTargum => 'מחפש את הפסוק הבא בתרגום…';

	/// he: 'הוסף לתרגומים שלי'
	String get pinTargum => 'הוסף לתרגומים שלי';

	/// he: 'הסר מהתרגומים שלי'
	String get unpinTargum => 'הסר מהתרגומים שלי';

	/// he: 'לחצו על עריכה כדי לבחור את התרגומים שלכם.'
	String get pinTargumHint => 'לחצו על עריכה כדי לבחור את התרגומים שלכם.';

	/// he: 'סמנו כוכב ליד התרגומים שתרצו להצמיד.'
	String get editTargumHint => 'סמנו כוכב ליד התרגומים שתרצו להצמיד.';

	/// he: 'פעולות קריאה'
	String get readerMenu => 'פעולות קריאה';

	/// he: 'שינוי גובה חלונית הלימוד'
	String get resizeCompanion => 'שינוי גובה חלונית הלימוד';

	/// he: 'כווץ לשורה אחת'
	String get companionPeek => 'כווץ לשורה אחת';

	/// he: 'חצי מסך'
	String get companionHalf => 'חצי מסך';

	/// he: 'כמעט מסך מלא'
	String get companionFull => 'כמעט מסך מלא';

	/// he: 'נעילה לפסוק'
	String get pinCompanion => 'נעילה לפסוק';

	/// he: 'חזרה למעקב אחרי הפסוק הנוכחי'
	String get unpinCompanion => 'חזרה למעקב אחרי הפסוק הנוכחי';

	/// he: 'נעול על $locked · עבור ל$current'
	String companionLocked({required Object locked, required Object current}) => 'נעול על ${locked} · עבור ל${current}';

	/// he: 'סיום'
	String get done => 'סיום';

	/// he: 'הערה'
	String get selectionNote => 'הערה';

	/// he: 'מראה'
	String get appearance => 'מראה';

	/// he: 'מערכת'
	String get systemTheme => 'מערכת';

	/// he: 'בהיר'
	String get lightTheme => 'בהיר';

	/// he: 'כהה'
	String get darkTheme => 'כהה';

	/// he: 'הערה חדשה'
	String get newNote => 'הערה חדשה';

	/// he: 'ההערות שלי'
	String get myNotes => 'ההערות שלי';

	/// he: 'ההערה שלך'
	String get yourNote => 'ההערה שלך';

	/// he: 'שמור הערה'
	String get saveNote => 'שמור הערה';

	/// he: 'סימון'
	String get highlight => 'סימון';

	/// he: 'צבע סימון'
	String get highlightColor => 'צבע סימון';

	/// he: 'זהב'
	String get gold => 'זהב';

	/// he: 'כחול'
	String get blue => 'כחול';

	/// he: 'ירוק'
	String get green => 'ירוק';

	/// he: 'ורוד'
	String get pink => 'ורוד';

	/// he: 'העתק'
	String get copyText => 'העתק';

	/// he: 'שתף'
	String get shareText => 'שתף';

	/// he: 'בטל בחירה'
	String get cancelSelection => 'בטל בחירה';

	/// he: 'נבחרו $count מילים · $source'
	String selectedWords({required Object count, required Object source}) => 'נבחרו ${count} מילים · ${source}';

	/// he: 'לפי ספר'
	String get byBook => 'לפי ספר';

	/// he: 'לפי תאריך'
	String get byDate => 'לפי תאריך';

	/// he: 'לפי אוסף'
	String get byCollection => 'לפי אוסף';

	/// he: 'ייצוא כל ההערות'
	String get exportNotes => 'ייצוא כל ההערות';

	/// he: 'כל הצבעים'
	String get allColors => 'כל הצבעים';

	/// he: 'ללא אוסף'
	String get noCollection => 'ללא אוסף';

	/// he: 'הצג הכל'
	String get showAll => 'הצג הכל';

	/// he: 'חיפוש בטקסטים'
	String get searchTexts => 'חיפוש בטקסטים';

	/// he: 'חפש ״$query״ בכל הטקסטים'
	String searchForText({required Object query}) => 'חפש ״${query}״ בכל הטקסטים';

	/// he: 'נושא: $name'
	String authorTopic({required Object name}) => 'נושא: ${name}';

	/// he: 'בקריאה'
	String get inReading => 'בקריאה';

	/// he: 'עקוב אחרי המחבר'
	String get followAuthor => 'עקוב אחרי המחבר';

	/// he: 'הפסק לעקוב אחרי המחבר'
	String get unfollowAuthor => 'הפסק לעקוב אחרי המחבר';

	/// he: 'חיפוש בכל ספרי המחבר…'
	String get searchAuthorWorks => 'חיפוש בכל ספרי המחבר…';

	/// he: 'כל הספרים'
	String get allBooks => 'כל הספרים';

	/// he: 'הצג פחות'
	String get showLess => 'הצג פחות';

	/// he: 'קפוץ'
	String get jumpShort => 'קפוץ';

	/// he: 'הדף של היום'
	String get todayDaf => 'הדף של היום';

	/// he: 'עצרת בקטע $segment · $date'
	String resumeAt({required Object segment, required Object date}) => 'עצרת בקטע ${segment} · ${date}';

	/// he: '$done מתוך $total פרקים · $percent'
	String chaptersCompleted({required Object done, required Object total, required Object percent}) => '${done} מתוך ${total} פרקים · ${percent}';
}

// Path: tracker
class Translations$tracker$he {
	Translations$tracker$he._(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// he: 'פירוש בתוך הפסוק'
	String get inline => 'פירוש בתוך הפסוק';

	/// he: 'שמו״ת'
	String get weekShort => 'שמו״ת';

	/// he: 'שנים מקרא ואחד תרגום'
	String get weekTitle => 'שנים מקרא ואחד תרגום';

	/// he: '$verses פסוקים · $comments פירושים נקראו'
	String inlineProgress({required Object verses, required Object comments}) => '${verses} פסוקים · ${comments} פירושים נקראו';

	/// he: 'מתחת לכל פסוק:'
	String get everyVerse => 'מתחת לכל פסוק:';

	/// he: '+ צרף מפרש'
	String get addAll => '+ צרף מפרש';

	/// he: '+ מפרש לפסוק'
	String get addOne => '+ מפרש לפסוק';

	/// he: 'הסר את $name'
	String remove({required Object name}) => 'הסר את ${name}';

	/// he: 'קפל'
	String get fold => 'קפל';

	/// he: 'פתח'
	String get open => 'פתח';

	/// he: 'מקופל — לא נספר בקריאה'
	String get folded => 'מקופל — לא נספר בקריאה';

	/// he: 'פסוק $verse'
	String verse({required Object verse}) => 'פסוק ${verse}';

	/// he: 'ד״ה $phrase'
	String opening({required Object phrase}) => 'ד״ה ${phrase}';

	/// he: 'מקרא'
	String get scripture => 'מקרא';

	/// he: 'פעם ראשונה'
	String get first => 'פעם ראשונה';

	/// he: 'פעם שנייה'
	String get second => 'פעם שנייה';

	/// he: 'צמוד לפסוק'
	String get attached => 'צמוד לפסוק';

	/// he: 'עם התרגום'
	String get withTranslation => 'עם התרגום';

	/// he: 'ה״אחד״:'
	String get one => 'ה״אחד״:';

	/// he: 'אונקלוס'
	String get onkelos => 'אונקלוס';

	/// he: 'תרגום אונקלוס'
	String get onkelosTitle => 'תרגום אונקלוס';

	/// he: 'אונקלוס + רש״י'
	String get withRashi => 'אונקלוס + רש״י';

	/// he: 'פרשת $name · עד שבת · עוד $days ימים'
	String portion({required Object name, required Object days}) => 'פרשת ${name} · עד שבת · עוד ${days} ימים';

	/// he: 'פרשת $name · שבת היום'
	String shabbat({required Object name}) => 'פרשת ${name} · שבת היום';

	List<String> get aliyot => [
		'ראשון',
		'שני',
		'שלישי',
		'רביעי',
		'חמישי',
		'שישי',
		'שביעי',
		'מפטיר',
	];

	/// he: '$aliyah · $done מתוך $total פסוקים הושלמו'
	String aliyahProgress({required Object aliyah, required Object done, required Object total}) => '${aliyah} · ${done} מתוך ${total} פסוקים הושלמו';

	/// he: '$done מתוך $total נקראו'
	String unitsRead({required Object done, required Object total}) => '${done} מתוך ${total} נקראו';

	/// he: 'הושלם'
	String get complete => 'הושלם';

	/// he: 'פסוק $verse הושלם'
	String inlineDone({required Object verse}) => 'פסוק ${verse} הושלם';

	/// he: 'פסוק $verse — שנים ואחד'
	String weeklyDone({required Object verse}) => 'פסוק ${verse} — שנים ואחד';

	/// he: 'אתם ב־$name · $verse'
	String at({required Object name, required Object verse}) => 'אתם ב־${name} · ${verse}';

	/// he: 'מעקב ידני'
	String get manual => 'מעקב ידני';

	/// he: 'סמן קריאה: $name'
	String mark({required Object name}) => 'סמן קריאה: ${name}';

	/// he: 'בטל קריאה: $name'
	String unmark({required Object name}) => 'בטל קריאה: ${name}';

	/// he: '[$name על פסוק $verse]'
	String placeholder({required Object name, required Object verse}) => '[${name} על פסוק ${verse}]';
}

/// The flat map containing all translations for locale <he>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'tracker.inline' => 'פירוש בתוך הפסוק',
			'tracker.weekShort' => 'שמו״ת',
			'tracker.weekTitle' => 'שנים מקרא ואחד תרגום',
			'tracker.inlineProgress' => ({required Object verses, required Object comments}) => '${verses} פסוקים · ${comments} פירושים נקראו',
			'tracker.everyVerse' => 'מתחת לכל פסוק:',
			'tracker.addAll' => '+ צרף מפרש',
			'tracker.addOne' => '+ מפרש לפסוק',
			'tracker.remove' => ({required Object name}) => 'הסר את ${name}',
			'tracker.fold' => 'קפל',
			'tracker.open' => 'פתח',
			'tracker.folded' => 'מקופל — לא נספר בקריאה',
			'tracker.verse' => ({required Object verse}) => 'פסוק ${verse}',
			'tracker.opening' => ({required Object phrase}) => 'ד״ה ${phrase}',
			'tracker.scripture' => 'מקרא',
			'tracker.first' => 'פעם ראשונה',
			'tracker.second' => 'פעם שנייה',
			'tracker.attached' => 'צמוד לפסוק',
			'tracker.withTranslation' => 'עם התרגום',
			'tracker.one' => 'ה״אחד״:',
			'tracker.onkelos' => 'אונקלוס',
			'tracker.onkelosTitle' => 'תרגום אונקלוס',
			'tracker.withRashi' => 'אונקלוס + רש״י',
			'tracker.portion' => ({required Object name, required Object days}) => 'פרשת ${name} · עד שבת · עוד ${days} ימים',
			'tracker.shabbat' => ({required Object name}) => 'פרשת ${name} · שבת היום',
			'tracker.aliyot.0' => 'ראשון',
			'tracker.aliyot.1' => 'שני',
			'tracker.aliyot.2' => 'שלישי',
			'tracker.aliyot.3' => 'רביעי',
			'tracker.aliyot.4' => 'חמישי',
			'tracker.aliyot.5' => 'שישי',
			'tracker.aliyot.6' => 'שביעי',
			'tracker.aliyot.7' => 'מפטיר',
			'tracker.aliyahProgress' => ({required Object aliyah, required Object done, required Object total}) => '${aliyah} · ${done} מתוך ${total} פסוקים הושלמו',
			'tracker.unitsRead' => ({required Object done, required Object total}) => '${done} מתוך ${total} נקראו',
			'tracker.complete' => 'הושלם',
			'tracker.inlineDone' => ({required Object verse}) => 'פסוק ${verse} הושלם',
			'tracker.weeklyDone' => ({required Object verse}) => 'פסוק ${verse} — שנים ואחד',
			'tracker.at' => ({required Object name, required Object verse}) => 'אתם ב־${name} · ${verse}',
			'tracker.manual' => 'מעקב ידני',
			'tracker.mark' => ({required Object name}) => 'סמן קריאה: ${name}',
			'tracker.unmark' => ({required Object name}) => 'בטל קריאה: ${name}',
			'tracker.placeholder' => ({required Object name, required Object verse}) => '[${name} על פסוק ${verse}]',
			'passagesRead' => ({required Object read, required Object total}) => '${read} מתוך ${total} פסוקים נקראו',
			'markThrough' => 'סמן עד כאן',
			'automatic' => 'מעקב גלילה',
			'readingMap' => 'מפת קריאה',
			'readTimes' => ({required Object count}) => 'נקרא ×${count}',
			'firstReading' => 'קריאה ראשונה',
			'skimmed' => 'רפרוף — לא נספר',
			'bookReadingTotal' => ({required Object sources, required Object passes}) => 'בספר: ${sources} מקורות נקראו · ${passes} קריאות',
			'lastReading' => ({required Object date}) => 'קריאה אחרונה: ${date}',
			'readAgain' => 'קרא שוב',
			'startHere' => 'התחל כאן',
			'nextUnread' => ({required Object source}) => 'המשך ממקור ${source} שטרם נקרא',
			'skippedSources' => ({required Object sources, required Object target}) => 'דילגתם על ${sources} כשקפצתם ל־${target}',
			'fillGap' => 'השלימו',
			'resetReading' => 'איפוס',
			'resetReadingPrompt' => ({required Object section}) => 'למחוק את התקדמות הקריאה ואת מספר הקריאות של ${section}?',
			'readingCompleted' => ({required Object source}) => 'סעיף ${source} נקרא',
			'rereadCompleted' => ({required Object source, required Object time}) => 'חזרה על סעיף ${source} · ${time}',
			'readingSecondTime' => 'פעם שנייה',
			'readingThirdTime' => 'פעם שלישית',
			'readingNthTime' => ({required Object count}) => 'פעם ${count}',
			'readingBatchCompleted' => ({required Object count}) => '${count} סעיפים סומנו כנקראו',
			'showReadingHorizon' => 'הצג קו מיקוד קריאה',
			'hideReadingHorizon' => 'הסתר קו מיקוד קריאה',
			'readingLineNumber' => ({required Object line}) => 'שורה ${line}',
			'manual' => 'ידני',
			'currentPassage' => ({required Object verse}) => 'אתם בפסוק ${verse}',
			'togglePassageRead' => ({required Object verse, required Object state}) => 'פסוק ${verse}: ${state}. הקישו לשינוי',
			'passageRead' => 'נקרא',
			'passageUnread' => 'טרם נקרא',
			'markerHint' => 'גללו למעקב אחר המילה הראשונה בשורה, או הקישו על הקו לסימון ידני',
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
			'topics' => 'נושאים',
			'progress' => 'התקדמות',
			'find' => 'חיפוש',
			'jump' => 'קפוץ אל',
			'librarySearch' => 'חיפוש בכל הספרייה…',
			'resume' => 'המשך ללמוד',
			'allProgress' => 'כל ההתקדמות',
			'daily' => 'לימוד היום',
			'discover' => 'נושאים לעיון',
			'allTopics' => 'כל הנושאים',
			'morning' => 'בוקר טוב',
			'afternoon' => 'צהריים טובים',
			'evening' => 'ערב טוב',
			'start' => 'התחלת הלימוד',
			'continueReading' => 'המשך',
			'chapter' => 'פרק',
			'chapters' => 'פרקים',
			'verse' => 'קטע',
			'recent' => 'אחרונים',
			'chooseBook' => 'החלף ספר',
			'chooseChapter' => 'בחרו פרק',
			'readLabel' => 'נקרא',
			'stopped' => 'כאן עצרת',
			'openLabel' => 'פתיחה',
			'texts' => 'טקסטים',
			'sheets' => 'דפי מקורות',
			'sources' => 'מקורות',
			'subtopics' => 'תת־נושאים',
			'relatedTopics' => 'נושאים קשורים',
			'noResults' => 'לא נמצאו תוצאות.',
			'loadError' => 'לא ניתן לטעון את הנתונים.',
			'filter' => 'סינון',
			'relevance' => 'רלוונטיות',
			'chronological' => 'סדר כרונולוגי',
			'forms' => 'כולל צורות דקדוקיות',
			'phrase' => 'המקור של הביטוי',
			'more' => 'עוד',
			'inChapter' => 'בפרק',
			'inBook' => 'בכל הספר',
			'includeEn' => 'גם בתרגום',
			'close' => 'סגירה',
			'settings' => 'אפשרויות קריאה',
			'translations' => 'תרגומים',
			'linked' => 'מקורות מקושרים',
			'alongside' => 'פתח לצד הטקסט',
			'bookmarks' => 'סימניות',
			'notes' => 'הערות שלי',
			'history' => 'היסטוריה',
			'collection' => 'אוסף',
			'newCollection' => 'אוסף חדש',
			'note' => 'הערה אישית',
			'remove' => 'הסרה',
			'edit' => 'עריכה',
			'allItems' => 'הכל',
			'empty' => 'עדיין אין כאן פריטים.',
			'streak' => 'רצף לימוד',
			'days' => 'ימים',
			'week' => 'השבוע',
			'autoRead' => 'סימון אוטומטי של פסוקים בזמן גלילה',
			'markRead' => 'סימון כנקרא',
			'startPlan' => 'התחל מסלול: תנ״ך בשנה',
			'plan' => 'תנ״ך בשנה',
			'planDayLabel' => 'יום במסלול',
			'finishIn' => 'בקצב השבועי שלך, ימים לסיום',
			'cancel' => 'ביטול',
			'matches' => 'התאמות',
			'bookmarkSource' => 'שמירת מקור',
			'local' => 'נשמר במכשיר בלבד',
			'browse' => 'עיון בספרים',
			'size' => 'גודל הכתב',
			'chapterRef' => 'פרק או מראה מקום',
			'firstStudy' => 'המסע מתחיל כאן',
			'sourceText' => 'טקסט המקור',
			'endPlan' => 'סיום המסלול',
			'activity' => 'פעילות השבוע',
			'moreAuthors' => 'כל המפרשים',
			'noRead' => 'פרקים שייקראו יופיעו כאן.',
			'choose' => 'בחירה',
			'sameDay' => 'היום',
			'babylonianTalmud' => 'תלמוד בבלי',
			'findBook' => 'עיון לפי ספר או מחבר',
			'bookTitle' => 'חיפוש ספר או מחבר',
			'books' => 'ספרים',
			'authors' => 'מחברים',
			'author' => 'מחבר',
			'byAuthor' => 'לפי מחבר',
			'byTitle' => 'לפי שם ספר',
			'periods' => 'כל התקופות',
			'tannaim' => 'תנאים',
			'amoraim' => 'אמוראים',
			'geonim' => 'גאונים',
			'rishonim' => 'ראשונים',
			'acharonim' => 'אחרונים',
			'modernEra' => 'העת החדשה',
			'unknownPeriod' => 'תקופה לא ידועה',
			'loading' => 'טוען…',
			'searchCommentator' => 'חיפוש מפרש — שם, ספר או מחבר',
			'myCommentators' => 'המפרשים שלי',
			'mineShort' => 'שלי:',
			'previousCommentator' => 'המפרש הקודם',
			'nextCommentator' => 'המפרש הבא',
			'commentatorPosition' => ({required Object position, required Object total}) => '${position} מתוך ${total}',
			'commentatorsOn' => ({required Object count}) => '${count} מפרשים על',
			'currentCommentator' => 'פתוח',
			'readingLine' => 'קו הקריאה',
			'commentatorOn' => ({required Object author, required Object source}) => '${author} על ${source}',
			'noCommentOnVerse' => ({required Object author, required Object verse}) => 'ל${author} אין פירוש על פסוק ${verse}.',
			'nextCommentOnVerse' => ({required Object verse}) => 'הפירוש הבא שלו: פסוק ${verse}',
			'noLaterComment' => 'אין פירוש נוסף שלו בפרק זה.',
			'checkingCommentary' => 'בודק היכן נמצא הפירוש הבא…',
			'rishonimSpan' => 'המאות ה־11–15',
			'acharonimSpan' => 'המאות ה־16–18',
			'modernSpan' => 'המאות ה־19–20',
			'pinCommentator' => 'הוסף למפרשים שלי',
			'unpinCommentator' => 'הסר מהמפרשים שלי',
			'pinCommentatorHint' => 'לחצו על עריכה כדי לבחור את המפרשים שלכם.',
			'editCommentatorHint' => 'סמנו כוכב ליד המפרשים שתרצו להצמיד.',
			'noCommentatorMatches' => 'אין מפרש בשם הזה על הפסוק. נסו לחפש בכל הספרייה.',
			'searchTargum' => 'חיפוש תרגום',
			'myTargums' => 'התרגומים שלי',
			'previousTargum' => 'התרגום הקודם',
			'nextTargum' => 'התרגום הבא',
			'targumsOn' => ({required Object count}) => '${count} תרגומים על',
			'noTargums' => 'אין תרגומים על הקטע הזה.',
			'noTargumOnVerse' => ({required Object author, required Object verse}) => 'אין טקסט של ${author} בפסוק ${verse}.',
			'nextTargumOnVerse' => ({required Object verse}) => 'התרגום הבא מופיע בפסוק ${verse}.',
			'noLaterTargum' => 'אין טקסט נוסף בתרגום הזה בהמשך הפרק.',
			'checkingTargum' => 'מחפש את הפסוק הבא בתרגום…',
			'pinTargum' => 'הוסף לתרגומים שלי',
			'unpinTargum' => 'הסר מהתרגומים שלי',
			'pinTargumHint' => 'לחצו על עריכה כדי לבחור את התרגומים שלכם.',
			'editTargumHint' => 'סמנו כוכב ליד התרגומים שתרצו להצמיד.',
			'readerMenu' => 'פעולות קריאה',
			'resizeCompanion' => 'שינוי גובה חלונית הלימוד',
			'companionPeek' => 'כווץ לשורה אחת',
			'companionHalf' => 'חצי מסך',
			'companionFull' => 'כמעט מסך מלא',
			'pinCompanion' => 'נעילה לפסוק',
			'unpinCompanion' => 'חזרה למעקב אחרי הפסוק הנוכחי',
			'companionLocked' => ({required Object locked, required Object current}) => 'נעול על ${locked} · עבור ל${current}',
			'done' => 'סיום',
			'selectionNote' => 'הערה',
			'appearance' => 'מראה',
			'systemTheme' => 'מערכת',
			'lightTheme' => 'בהיר',
			'darkTheme' => 'כהה',
			'newNote' => 'הערה חדשה',
			'myNotes' => 'ההערות שלי',
			'yourNote' => 'ההערה שלך',
			'saveNote' => 'שמור הערה',
			'highlight' => 'סימון',
			'highlightColor' => 'צבע סימון',
			'gold' => 'זהב',
			'blue' => 'כחול',
			'green' => 'ירוק',
			'pink' => 'ורוד',
			'copyText' => 'העתק',
			'shareText' => 'שתף',
			'cancelSelection' => 'בטל בחירה',
			'selectedWords' => ({required Object count, required Object source}) => 'נבחרו ${count} מילים · ${source}',
			'byBook' => 'לפי ספר',
			'byDate' => 'לפי תאריך',
			'byCollection' => 'לפי אוסף',
			'exportNotes' => 'ייצוא כל ההערות',
			'allColors' => 'כל הצבעים',
			'noCollection' => 'ללא אוסף',
			'showAll' => 'הצג הכל',
			'searchTexts' => 'חיפוש בטקסטים',
			'searchForText' => ({required Object query}) => 'חפש ״${query}״ בכל הטקסטים',
			'authorTopic' => ({required Object name}) => 'נושא: ${name}',
			'inReading' => 'בקריאה',
			'followAuthor' => 'עקוב אחרי המחבר',
			'unfollowAuthor' => 'הפסק לעקוב אחרי המחבר',
			'searchAuthorWorks' => 'חיפוש בכל ספרי המחבר…',
			'allBooks' => 'כל הספרים',
			'showLess' => 'הצג פחות',
			'jumpShort' => 'קפוץ',
			'todayDaf' => 'הדף של היום',
			'resumeAt' => ({required Object segment, required Object date}) => 'עצרת בקטע ${segment} · ${date}',
			'chaptersCompleted' => ({required Object done, required Object total, required Object percent}) => '${done} מתוך ${total} פרקים · ${percent}',
			_ => null,
		};
	}
}
