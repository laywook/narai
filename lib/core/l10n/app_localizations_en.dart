// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Narai';

  @override
  String get decksTitle => 'Decks';

  @override
  String get createDeck => 'Create deck';

  @override
  String get deckName => 'Deck name';

  @override
  String get glossLanguage => 'Meanings are written in';

  @override
  String get languageIndonesian => 'Indonesian';

  @override
  String get languageEnglish => 'English';

  @override
  String get deckLanguageLocked =>
      'This language cannot be changed after the deck is created.';

  @override
  String entriesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words',
      one: '1 word',
    );
    return '$_temp0';
  }

  @override
  String get deckSettings => 'Deck settings';

  @override
  String get newEntriesPerDay => 'New words per day';

  @override
  String get reviewsPerDay => 'Cards per day';

  @override
  String get roundSize => 'Cards per round';

  @override
  String get leechThreshold => 'Lapse limit per card';

  @override
  String get unlockStability => 'Meaning questions after (days)';

  @override
  String get dayBoundary => 'Day starts at';

  @override
  String get reminders => 'Daily reminder';

  @override
  String get reminderTime => 'Reminder time';

  @override
  String get deckSaveError => 'Could not save the deck.';

  @override
  String get settingsSaveError => 'Could not save the settings.';

  @override
  String get selectDirection => 'Keep at least one direction enabled.';

  @override
  String get answerPrompt => 'Choose the correct meaning';

  @override
  String get answerPromptReading => 'Choose the correct reading';

  @override
  String get answerPromptKanji => 'Choose the correct kanji';

  @override
  String get next => 'Next';

  @override
  String get correct => 'Correct';

  @override
  String get wrongAnswer => 'Wrong';

  @override
  String incorrect(String answer) {
    return 'Wrong. The correct answer is: $answer';
  }

  @override
  String get noCardsDue => 'No cards to review.';

  @override
  String get reportDecoy => 'Report this decoy';

  @override
  String get decoyReported => 'Decoy removed and the pool refilled.';

  @override
  String get decoyReportError => 'Could not report the decoy.';

  @override
  String get regenerateDecoys => 'Regenerate all decoys';

  @override
  String get decoyPoolFailed => 'Some decoys could not be made.';

  @override
  String get decoysRegenerated => 'Decoys regenerated.';

  @override
  String get regenerateError => 'Could not regenerate decoys.';

  @override
  String get replaceManualTitle => 'Replace these decoys?';

  @override
  String get replaceManualBody =>
      'This pool is marked as edited by you. Regenerating replaces its decoys.';

  @override
  String get replaceManual => 'Replace';

  @override
  String get aiDecoysWorking => 'Asking the AI for better decoys…';

  @override
  String get aiDecoysNoReply =>
      'The AI did not return usable decoys, so these offline ones stay.';

  @override
  String aiDecoysRejected(String items) {
    return 'Too few AI decoys were usable, so these offline ones stay. Rejected: $items.';
  }

  @override
  String get rejectedDuplicate => 'repeated or reported';

  @override
  String get rejectedScript => 'wrong script';

  @override
  String get rejectedLength => 'wrong length';

  @override
  String get rejectedMeanings => 'too many meanings';

  @override
  String get rejectedOverlap => 'too close to the answer';

  @override
  String get rejectedAlsoCorrect => 'could also be correct';

  @override
  String decoysRejected(String items) {
    return 'Not saved: $items. A decoy must differ from the answer and the other decoys, with a similar length and script.';
  }

  @override
  String get decoysIncomplete =>
      'Saved. This word stays out of some reviews until each decoy set has three decoys.';

  @override
  String reviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reviews saved',
      one: '1 review saved',
    );
    return '$_temp0';
  }

  @override
  String get loadError => 'Could not load the card.';

  @override
  String get retry => 'Try again';

  @override
  String get addEntry => 'Add word';

  @override
  String get editEntry => 'Edit word';

  @override
  String get exampleSentence => 'Example sentence';

  @override
  String get exampleTranslation => 'Example translation';

  @override
  String get partOfSpeechHelp =>
      'Comma-separated dictionary tags, such as n, v1.';

  @override
  String get decoyPools => 'Decoys';

  @override
  String get regeneratePool => 'Regenerate';

  @override
  String get reading => 'Reading';

  @override
  String get writingType => 'Writing type';

  @override
  String get writingTypeKanji => 'Kanji';

  @override
  String get writingTypeKana => 'Usually kana';

  @override
  String get writingTypeKatakana => 'Katakana';

  @override
  String get kanjiDirections => 'Also study kanji directions';

  @override
  String get partOfSpeech => 'Part of speech';

  @override
  String get gloss => 'Meaning';

  @override
  String get suggestWithAi => 'Suggest with AI';

  @override
  String get useSuggestion => 'Use suggestion';

  @override
  String get suggestFailed =>
      'Could not get a suggestion. Type the meaning yourself.';

  @override
  String get suggestTemporaryFailure =>
      'AI is temporarily unavailable. Try again or type the meaning yourself.';

  @override
  String get suggestSetupFailure =>
      'Could not use the AI provider. Check its settings, or type the meaning yourself.';

  @override
  String get suggestDailyLimit =>
      'The AI provider\'s daily limit is reached. Try again tomorrow or type the meaning yourself.';

  @override
  String get meaningDecoys => 'Meaning decoys';

  @override
  String meaningDecoy(int number) {
    return 'Decoy $number';
  }

  @override
  String get save => 'Save';

  @override
  String get saveAndAddAnother => 'Save, add another';

  @override
  String entrySaved(String word) {
    return '$word saved.';
  }

  @override
  String get discardChangesTitle => 'Discard changes?';

  @override
  String get discardChangesBody => 'Your unsaved changes will be lost.';

  @override
  String get discardChanges => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get saveError => 'Could not save the word.';

  @override
  String get duplicateEntry => 'This word is already in your deck.';

  @override
  String get noEntries => 'No words yet. Add one to get started.';

  @override
  String get searchEntries => 'Search words';

  @override
  String get noMatchingEntries => 'No words match your search.';

  @override
  String get review => 'Review';

  @override
  String get startReview => 'Start review';

  @override
  String get faceKanji => 'kanji';

  @override
  String get faceReading => 'reading';

  @override
  String get faceGloss => 'meaning';

  @override
  String get dictionaryNoMatch => 'Not in the dictionary.';

  @override
  String get lookupError => 'Could not load the dictionary.';

  @override
  String get dictionaryNotReady =>
      'The dictionary is still downloading. Type the reading yourself.';

  @override
  String get dictionaryChecking => 'Checking the dictionary…';

  @override
  String dictionaryDownloading(String received, String total) {
    return 'Downloading dictionary, $received of $total MB';
  }

  @override
  String get dictionaryCancel => 'Cancel';

  @override
  String get dictionaryPaused => 'Dictionary download paused.';

  @override
  String get dictionaryResume => 'Resume';

  @override
  String get dictionaryNotDownloaded => 'Dictionary not downloaded yet.';

  @override
  String get dictionaryDownload => 'Download';

  @override
  String get dictionaryFailed => 'Could not download the dictionary.';

  @override
  String get dictionaryPackTitle => 'Dictionary';

  @override
  String get dictionaryPackIntro =>
      'To look up the readings and meanings of new words. You can change it later in Settings.';

  @override
  String get dictionaryPackSwitchHelp =>
      'The old dictionary keeps working until the new one is ready. Your decks and review history do not change.';

  @override
  String dictionaryPackName(String pack) {
    String _temp0 = intl.Intl.selectLogic(pack, {
      'full': 'Full JMdict',
      'other': 'JLPT N5–N1',
    });
    return '$_temp0';
  }

  @override
  String dictionaryPackDetails(String pack) {
    String _temp0 = intl.Intl.selectLogic(pack, {
      'full': 'About 295,000 words, most without a JLPT level. Uses 65 MB.',
      'other': 'About 8,800 words for the JLPT exams. Uses 25 MB.',
    });
    return '$_temp0';
  }

  @override
  String get dictionaryPackKeep => 'Keep this dictionary';

  @override
  String get attributionTitle => 'About Narai';

  @override
  String get attributionJmdict =>
      'JMdict © Electronic Dictionary Research and Development Group (EDRDG), CC BY-SA 4.0.';

  @override
  String get attributionJlpt =>
      'JLPT vocabulary lists © Jonathan Waller (tanos.co.uk), CC BY.';

  @override
  String get attributionFont =>
      'Zen Old Mincho © 2021, Zen Kaku Gothic New © 2022, Klee One © 2020 and BIZ UDMincho © 2022 by The Zen Old Mincho, Zen Kaku Gothic, Klee and BIZ UDMincho Project Authors, SIL Open Font License 1.1.';

  @override
  String get attributionChanges =>
      'The dictionary is reduced to words, readings, parts of speech, and short definitions. The JLPT dictionary keeps only N5–N1 words. Changes follow the CC BY-SA 4.0 licence.';

  @override
  String jlptLevel(int level) {
    return 'JLPT N$level';
  }

  @override
  String get posNoun => 'noun';

  @override
  String get posVerb => 'verb';

  @override
  String get posAdjective => 'adjective';

  @override
  String get posAdverb => 'adverb';

  @override
  String get posExpression => 'expression';

  @override
  String get posConjunction => 'conjunction';

  @override
  String get posParticle => 'particle';

  @override
  String get posCounter => 'counter';

  @override
  String get posPrefix => 'prefix';

  @override
  String get posSuffix => 'suffix';

  @override
  String get posOther => 'other';

  @override
  String roundRecap(int round) {
    return 'Round $round';
  }

  @override
  String roundScore(int correct, int size) {
    return '$correct of $size correct';
  }

  @override
  String averageResponse(String seconds) {
    return 'Average $seconds s per card';
  }

  @override
  String remainingCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cards remaining',
      one: '1 card remaining',
    );
    return '$_temp0';
  }

  @override
  String get nextRound => 'Next round';

  @override
  String get finishReview => 'Finish session';

  @override
  String get doneReview => 'Done';

  @override
  String get sessionFinished => 'Session finished';

  @override
  String get reviewDailyLimit => 'Daily review limit reached.';

  @override
  String sessionProgress(int correct, int total) {
    return '$correct / $total correct';
  }

  @override
  String get gradeAgain => 'Again';

  @override
  String get gradeHard => 'Hard';

  @override
  String get gradeGood => 'Good';

  @override
  String get gradeEasy => 'Easy';

  @override
  String get llmProviders => 'AI providers';

  @override
  String get llmProvidersEmpty =>
      'No providers yet. Add one to generate meaning decoys.';

  @override
  String get addProvider => 'Add provider';

  @override
  String get editProvider => 'Edit provider';

  @override
  String get deleteEntry => 'Delete word';

  @override
  String get deleteDeck => 'Delete deck';

  @override
  String get deleteError => 'Could not delete.';

  @override
  String get deleteProvider => 'Delete provider';

  @override
  String get providerType => 'Provider';

  @override
  String get providerTypeCustom => 'Custom (OpenAI-compatible)';

  @override
  String get providerLabel => 'Label';

  @override
  String get providerBaseUrl => 'Base URL';

  @override
  String get providerModel => 'Default model';

  @override
  String get providerApiKey => 'API key';

  @override
  String get providerApiKeyHint => 'Stored in the system Keychain/Keystore.';

  @override
  String get providerApiKeySet => 'A key is saved. Leave blank to keep it.';

  @override
  String get providerDailyTokenCap => 'Daily token cap';

  @override
  String get providerDailyCostCap => 'Daily cost cap (USD)';

  @override
  String get providerCostCapHint =>
      'Estimated from the default model\'s price.';

  @override
  String get providerNoCostCap =>
      'This model\'s price is unknown, so there is no dollar cap. Use the token cap.';

  @override
  String get providerCostCapRemoved =>
      'Saving removes the dollar cap. Set a daily token cap.';

  @override
  String get costCapUnchecked =>
      'The dollar cap cannot be checked for this model. Set a daily token cap.';

  @override
  String get providerPriority => 'Priority (lower first)';

  @override
  String get providerEnabled => 'Enabled';

  @override
  String get providerSaveError => 'Could not save the provider.';

  @override
  String get aiConsentTitle => 'Allow AI?';

  @override
  String aiConsentBody(String provider) {
    return 'If you agree, the word, reading, meaning, part of speech and a few answers from the same deck are sent to $provider to make suggestions and decoys. Nothing else is sent. You can revoke this consent at any time.';
  }

  @override
  String get aiConsentAgree => 'Agree';

  @override
  String get aiConsentDecline => 'Not now';

  @override
  String get aiConsentGranted => 'AI consent granted.';

  @override
  String get aiConsentRevoked => 'AI consent revoked.';

  @override
  String get grantAiConsent => 'Allow';

  @override
  String get revokeAiConsent => 'Revoke consent';

  @override
  String get invalidProvider =>
      'Fill in the label, model and base URL. Caps must be greater than zero.';

  @override
  String get insecureBaseUrl =>
      'Use an https:// address. http:// is only allowed for localhost and private networks.';

  @override
  String get noApiKey => 'Add an API key first.';

  @override
  String get testConnection => 'Test connection';

  @override
  String connectionOk(String reply) {
    return 'Connection OK: $reply';
  }

  @override
  String connectionFailed(String error) {
    return 'Connection failed: $error';
  }

  @override
  String usageTokensToday(String tokens) {
    return '$tokens tokens today';
  }

  @override
  String usageToday(String tokens, String cost) {
    return '$tokens tokens today, about $cost';
  }

  @override
  String get dailyCapReached =>
      'Daily cap reached. AI requests can resume tomorrow.';

  @override
  String get taskRouting => 'Provider per task';

  @override
  String get taskRoutingHelp =>
      'Choose a provider per task. Leave the model blank to use the provider\'s default; a cheaper verify model is a good idea.';

  @override
  String get routeAutomatic => 'Automatic';

  @override
  String get routeProvider => 'Provider';

  @override
  String get routeModel => 'Model (optional)';

  @override
  String get taskDecoys => 'Decoys';

  @override
  String get taskVerify => 'Verification';

  @override
  String get taskEnrich => 'Suggestions';

  @override
  String get settings => 'Settings';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get questionFont => 'Question font';

  @override
  String get questionFontMincho => 'Mincho';

  @override
  String get questionFontGothic => 'Gothic';

  @override
  String get questionFontTextbook => 'Textbook';

  @override
  String get autoAdvance => 'Continue automatically when correct';

  @override
  String get autoAdvanceHelp =>
      'The next card appears after a moment. Wrong answers still wait for Next.';

  @override
  String get exportBackup => 'Export backup';

  @override
  String get importBackup => 'Import backup';

  @override
  String get backupExported => 'Backup saved.';

  @override
  String get backupExportError => 'Could not export the backup.';

  @override
  String get backupImported => 'Backup restored.';

  @override
  String get backupImportError => 'Could not import the backup.';

  @override
  String get backupInvalidFile => 'This is not a valid Narai backup.';

  @override
  String backupVersionMismatch(int found, int supported) {
    return 'Backup schema version $found is not supported. This app uses version $supported.';
  }

  @override
  String get backupImportConfirmTitle => 'Restore backup?';

  @override
  String get backupImportConfirmBody =>
      'This replaces all current decks, words, cards, reviews and settings. API keys are not in the backup and must be entered again.';

  @override
  String decreaseNumber(String label) {
    return 'Decrease: $label';
  }

  @override
  String increaseNumber(String label) {
    return 'Increase: $label';
  }

  @override
  String get closeReview => 'Close review';

  @override
  String get comesBack => 'Comes back at the end of the round';

  @override
  String get cardPaused => 'This card is paused until you edit its word';

  @override
  String roundPosition(int position, int total, int correct) {
    return 'Card $position of $total in this round, $correct correct';
  }

  @override
  String get allCardsDone => 'All cards done';

  @override
  String missedWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words you got wrong',
      one: '1 word you got wrong',
    );
    return '$_temp0';
  }

  @override
  String get yourChoice => 'Your choice';

  @override
  String get sessionResults => 'Session results';

  @override
  String averageTime(String seconds) {
    return 'Average $seconds s';
  }

  @override
  String reviewCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Review $count cards',
      one: 'Review 1 card',
    );
    return '$_temp0';
  }

  @override
  String dueToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cards to review today',
      one: '1 card to review today',
    );
    return '$_temp0';
  }

  @override
  String get nothingToday => 'No cards today';

  @override
  String deckSummary(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words',
      one: '1 word',
    );
    String _temp1 = intl.Intl.selectLogic(language, {
      'id': 'Indonesian',
      'other': 'English',
    });
    return '$_temp0, meanings in $_temp1';
  }

  @override
  String get coverAnswers => 'Slide, cover all answers';

  @override
  String showAnswer(String word) {
    return 'Show the answer for $word';
  }

  @override
  String hideAnswer(String word) {
    return 'Cover the answer for $word';
  }

  @override
  String get closeSearch => 'Close search';

  @override
  String get wordHint => 'Write the word';

  @override
  String get readingHint => 'Write the reading';

  @override
  String get readingAutomatic => 'Filled in for you';

  @override
  String moreMatches(int count) {
    return 'Show $count more';
  }

  @override
  String get glossHint => 'Write the meaning';

  @override
  String glossLanguageHelp(String language) {
    String _temp0 = intl.Intl.selectLogic(language, {
      'id': 'Indonesian',
      'other': 'English',
    });
    return 'In $_temp0';
  }

  @override
  String dictionaryHint(String definition) {
    return 'Dictionary: $definition';
  }

  @override
  String get aiSuggestion => 'AI suggestion';

  @override
  String get exampleLabel => 'example';

  @override
  String get partOfSpeechUnset => 'not set';

  @override
  String get decoysAutomatic => 'Made automatically';

  @override
  String get decoyPoolsHelp => 'Wrong choices shown in reviews. Tap to edit.';

  @override
  String decoyOf(String face, int number) {
    return '$face decoy $number';
  }

  @override
  String regeneratePoolOf(String face) {
    return 'Regenerate $face decoys';
  }

  @override
  String deleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get deleteEntryBody =>
      'Its cards, decoys and review history are removed for good.';

  @override
  String deleteDeckBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words',
      one: '1 word',
    );
    return 'This permanently removes $_temp0 and all their review history. To keep a copy, export a backup in Settings first.';
  }

  @override
  String get decoysNotMade =>
      'Not enough decoys could be made. You can type your own.';

  @override
  String get deckDirections => 'Question directions';

  @override
  String get directionCorner => 'question, then answer';

  @override
  String directionLabel(String prompt, String answer) {
    return '$prompt to $answer';
  }

  @override
  String get directionsHelp =>
      'Questions from the meaning appear once you start to know the word.';

  @override
  String deckLanguageFixed(String language) {
    String _temp0 = intl.Intl.selectLogic(language, {
      'id': 'Indonesian',
      'other': 'English',
    });
    return 'Meanings in $_temp0. For another language, create a new deck.';
  }

  @override
  String get decoysStillMissing =>
      'Decoys regenerated. Some words still need more decoys.';

  @override
  String get reviewAllDecks => 'Reviews in every deck';

  @override
  String get reminderRefused =>
      'The reminder is off again. Allow Narai\'s notifications in your phone\'s settings first.';

  @override
  String get switchOn => 'On';

  @override
  String get switchOff => 'Off';

  @override
  String get appLanguage => 'App language';

  @override
  String get questionFontPending =>
      'Mincho is downloaded with the dictionary. Until then, the system font is used.';

  @override
  String get providersHelp =>
      'Tried in order. If the first one fails, Narai uses the next.';

  @override
  String get providersPrivacy =>
      'Only the word, reading, meaning, part of speech and a few answers from the same deck are sent. API keys are stored on your phone.';

  @override
  String providerOrder(int number) {
    return 'Number $number';
  }

  @override
  String get providerInactive => 'Disabled, so not used';

  @override
  String get providerNotAllowed => 'Not allowed yet, so not used';

  @override
  String get edit => 'Edit';

  @override
  String get deleteProviderBody =>
      'Its API key and usage records are removed too.';

  @override
  String usageTodayUnder(String tokens, String cost) {
    return '$tokens tokens today, under $cost';
  }

  @override
  String dictionaryPackSize(String pack) {
    String _temp0 = intl.Intl.selectLogic(pack, {
      'full': '26 MB',
      'other': '25 MB',
    });
    return '$_temp0';
  }

  @override
  String get dictionaryPackChoose => 'Choose a dictionary';

  @override
  String get welcomeMeaning => 'habit';

  @override
  String get welcomeLanguage =>
      'Choose the app\'s language. You can change it later in Settings.';

  @override
  String get welcomeNext => 'Continue';

  @override
  String get firstDeckTitle => 'Create your first deck';

  @override
  String get firstDeckHelp =>
      'You can start adding words while you wait for the dictionary.';

  @override
  String get deckNameHint => 'For example, JLPT N5';

  @override
  String get openAnswers => 'Slide, show all answers';

  @override
  String get slideSheet => 'Slide';

  @override
  String get slideSheetHint => 'or one word';

  @override
  String editEntryOf(String word) {
    return 'Edit $word';
  }

  @override
  String get reportProblem => 'Report a problem';

  @override
  String get reportDescription => 'What happened?';

  @override
  String get reportDetails => 'Technical details';

  @override
  String get reportDetailsHelp =>
      'These details help us find the cause. They can contain words from your decks. Remove anything you don\'t want to send.';

  @override
  String reportHelp(String address) {
    return '\"Send\" opens your email app. You can also copy the report and email it to $address.';
  }

  @override
  String get reportCopy => 'Copy report';

  @override
  String get reportSend => 'Send';

  @override
  String get reportCopied => 'Report copied.';

  @override
  String get reportNoEmailApp =>
      'Could not open an email app. Copy the report instead.';
}
