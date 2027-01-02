import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In id, this message translates to:
  /// **'Narai'**
  String get appTitle;

  /// No description provided for @decksTitle.
  ///
  /// In id, this message translates to:
  /// **'Dek'**
  String get decksTitle;

  /// No description provided for @createDeck.
  ///
  /// In id, this message translates to:
  /// **'Buat dek'**
  String get createDeck;

  /// No description provided for @deckName.
  ///
  /// In id, this message translates to:
  /// **'Nama dek'**
  String get deckName;

  /// No description provided for @glossLanguage.
  ///
  /// In id, this message translates to:
  /// **'Arti ditulis dalam bahasa'**
  String get glossLanguage;

  /// No description provided for @languageIndonesian.
  ///
  /// In id, this message translates to:
  /// **'Indonesia'**
  String get languageIndonesian;

  /// No description provided for @languageEnglish.
  ///
  /// In id, this message translates to:
  /// **'Inggris'**
  String get languageEnglish;

  /// No description provided for @deckLanguageLocked.
  ///
  /// In id, this message translates to:
  /// **'Bahasa ini tidak bisa diganti setelah dek dibuat.'**
  String get deckLanguageLocked;

  /// No description provided for @entriesCount.
  ///
  /// In id, this message translates to:
  /// **'{count} kata'**
  String entriesCount(int count);

  /// No description provided for @deckSettings.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan dek'**
  String get deckSettings;

  /// No description provided for @newEntriesPerDay.
  ///
  /// In id, this message translates to:
  /// **'Kata baru per hari'**
  String get newEntriesPerDay;

  /// No description provided for @reviewsPerDay.
  ///
  /// In id, this message translates to:
  /// **'Kartu per hari'**
  String get reviewsPerDay;

  /// No description provided for @roundSize.
  ///
  /// In id, this message translates to:
  /// **'Kartu per ronde'**
  String get roundSize;

  /// No description provided for @leechThreshold.
  ///
  /// In id, this message translates to:
  /// **'Batas lupa per kartu'**
  String get leechThreshold;

  /// No description provided for @unlockStability.
  ///
  /// In id, this message translates to:
  /// **'Soal arti setelah (hari)'**
  String get unlockStability;

  /// No description provided for @dayBoundary.
  ///
  /// In id, this message translates to:
  /// **'Hari dimulai pukul'**
  String get dayBoundary;

  /// No description provided for @reminders.
  ///
  /// In id, this message translates to:
  /// **'Pengingat harian'**
  String get reminders;

  /// No description provided for @reminderTime.
  ///
  /// In id, this message translates to:
  /// **'Waktu pengingat'**
  String get reminderTime;

  /// No description provided for @deckSaveError.
  ///
  /// In id, this message translates to:
  /// **'Dek gagal disimpan.'**
  String get deckSaveError;

  /// No description provided for @settingsSaveError.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan gagal disimpan.'**
  String get settingsSaveError;

  /// No description provided for @selectDirection.
  ///
  /// In id, this message translates to:
  /// **'Biarkan setidaknya satu arah aktif.'**
  String get selectDirection;

  /// No description provided for @answerPrompt.
  ///
  /// In id, this message translates to:
  /// **'Pilih arti yang benar'**
  String get answerPrompt;

  /// No description provided for @answerPromptReading.
  ///
  /// In id, this message translates to:
  /// **'Pilih bacaan yang benar'**
  String get answerPromptReading;

  /// No description provided for @answerPromptKanji.
  ///
  /// In id, this message translates to:
  /// **'Pilih kanji yang benar'**
  String get answerPromptKanji;

  /// No description provided for @next.
  ///
  /// In id, this message translates to:
  /// **'Berikutnya'**
  String get next;

  /// No description provided for @correct.
  ///
  /// In id, this message translates to:
  /// **'Benar'**
  String get correct;

  /// No description provided for @wrongAnswer.
  ///
  /// In id, this message translates to:
  /// **'Salah'**
  String get wrongAnswer;

  /// No description provided for @incorrect.
  ///
  /// In id, this message translates to:
  /// **'Salah. Jawaban yang benar: {answer}'**
  String incorrect(String answer);

  /// No description provided for @noCardsDue.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada kartu untuk diulas.'**
  String get noCardsDue;

  /// No description provided for @reportDecoy.
  ///
  /// In id, this message translates to:
  /// **'Laporkan pengecoh ini'**
  String get reportDecoy;

  /// No description provided for @decoyReported.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh dihapus dan kumpulan diisi ulang.'**
  String get decoyReported;

  /// No description provided for @decoyReportError.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh gagal dilaporkan.'**
  String get decoyReportError;

  /// No description provided for @regenerateDecoys.
  ///
  /// In id, this message translates to:
  /// **'Buat ulang semua pengecoh'**
  String get regenerateDecoys;

  /// No description provided for @decoyPoolFailed.
  ///
  /// In id, this message translates to:
  /// **'Sebagian pengecoh gagal dibuat.'**
  String get decoyPoolFailed;

  /// No description provided for @decoysRegenerated.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh dibuat ulang.'**
  String get decoysRegenerated;

  /// No description provided for @regenerateError.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh gagal dibuat ulang.'**
  String get regenerateError;

  /// No description provided for @replaceManualTitle.
  ///
  /// In id, this message translates to:
  /// **'Ganti pengecoh ini?'**
  String get replaceManualTitle;

  /// No description provided for @replaceManualBody.
  ///
  /// In id, this message translates to:
  /// **'Kumpulan ini ditandai sebagai hasil suntinganmu. Membuat ulang akan mengganti pengecohnya.'**
  String get replaceManualBody;

  /// No description provided for @replaceManual.
  ///
  /// In id, this message translates to:
  /// **'Ganti'**
  String get replaceManual;

  /// No description provided for @aiDecoysWorking.
  ///
  /// In id, this message translates to:
  /// **'Meminta pengecoh yang lebih baik dari AI…'**
  String get aiDecoysWorking;

  /// No description provided for @aiDecoysNoReply.
  ///
  /// In id, this message translates to:
  /// **'AI tidak memberi pengecoh yang bisa dipakai, jadi pengecoh luring ini dipertahankan.'**
  String get aiDecoysNoReply;

  /// No description provided for @aiDecoysRejected.
  ///
  /// In id, this message translates to:
  /// **'Terlalu sedikit pengecoh AI yang bisa dipakai, jadi pengecoh luring ini dipertahankan. Ditolak: {items}.'**
  String aiDecoysRejected(String items);

  /// No description provided for @rejectedDuplicate.
  ///
  /// In id, this message translates to:
  /// **'berulang atau pernah dilaporkan'**
  String get rejectedDuplicate;

  /// No description provided for @rejectedScript.
  ///
  /// In id, this message translates to:
  /// **'aksara salah'**
  String get rejectedScript;

  /// No description provided for @rejectedLength.
  ///
  /// In id, this message translates to:
  /// **'panjang tidak sesuai'**
  String get rejectedLength;

  /// No description provided for @rejectedMeanings.
  ///
  /// In id, this message translates to:
  /// **'terlalu banyak makna'**
  String get rejectedMeanings;

  /// No description provided for @rejectedOverlap.
  ///
  /// In id, this message translates to:
  /// **'terlalu mirip jawaban'**
  String get rejectedOverlap;

  /// No description provided for @rejectedAlsoCorrect.
  ///
  /// In id, this message translates to:
  /// **'bisa juga benar'**
  String get rejectedAlsoCorrect;

  /// No description provided for @decoysRejected.
  ///
  /// In id, this message translates to:
  /// **'Tidak disimpan: {items}. Pengecoh harus berbeda dari jawaban dan pengecoh lain, dengan panjang dan aksara yang mirip.'**
  String decoysRejected(String items);

  /// No description provided for @decoysIncomplete.
  ///
  /// In id, this message translates to:
  /// **'Tersimpan. Kata ini tidak muncul di sebagian ulasan sampai setiap set punya tiga pengecoh.'**
  String get decoysIncomplete;

  /// No description provided for @reviewCount.
  ///
  /// In id, this message translates to:
  /// **'{count} ulasan tersimpan'**
  String reviewCount(int count);

  /// No description provided for @loadError.
  ///
  /// In id, this message translates to:
  /// **'Kartu gagal dimuat.'**
  String get loadError;

  /// No description provided for @retry.
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get retry;

  /// No description provided for @addEntry.
  ///
  /// In id, this message translates to:
  /// **'Tambah kata'**
  String get addEntry;

  /// No description provided for @editEntry.
  ///
  /// In id, this message translates to:
  /// **'Ubah kata'**
  String get editEntry;

  /// No description provided for @exampleSentence.
  ///
  /// In id, this message translates to:
  /// **'Contoh kalimat'**
  String get exampleSentence;

  /// No description provided for @exampleTranslation.
  ///
  /// In id, this message translates to:
  /// **'Terjemahan contoh'**
  String get exampleTranslation;

  /// No description provided for @partOfSpeechHelp.
  ///
  /// In id, this message translates to:
  /// **'Tag kamus dipisah koma, misalnya n, v1.'**
  String get partOfSpeechHelp;

  /// No description provided for @decoyPools.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh'**
  String get decoyPools;

  /// No description provided for @regeneratePool.
  ///
  /// In id, this message translates to:
  /// **'Buat ulang'**
  String get regeneratePool;

  /// No description provided for @reading.
  ///
  /// In id, this message translates to:
  /// **'Bacaan'**
  String get reading;

  /// No description provided for @writingType.
  ///
  /// In id, this message translates to:
  /// **'Jenis tulisan'**
  String get writingType;

  /// No description provided for @writingTypeKanji.
  ///
  /// In id, this message translates to:
  /// **'Kanji'**
  String get writingTypeKanji;

  /// No description provided for @writingTypeKana.
  ///
  /// In id, this message translates to:
  /// **'Biasanya kana'**
  String get writingTypeKana;

  /// No description provided for @writingTypeKatakana.
  ///
  /// In id, this message translates to:
  /// **'Katakana'**
  String get writingTypeKatakana;

  /// No description provided for @kanjiDirections.
  ///
  /// In id, this message translates to:
  /// **'Pelajari juga arah kanji'**
  String get kanjiDirections;

  /// No description provided for @partOfSpeech.
  ///
  /// In id, this message translates to:
  /// **'Kelas kata'**
  String get partOfSpeech;

  /// No description provided for @gloss.
  ///
  /// In id, this message translates to:
  /// **'Arti'**
  String get gloss;

  /// No description provided for @suggestWithAi.
  ///
  /// In id, this message translates to:
  /// **'Saran dengan AI'**
  String get suggestWithAi;

  /// No description provided for @useSuggestion.
  ///
  /// In id, this message translates to:
  /// **'Pakai saran'**
  String get useSuggestion;

  /// No description provided for @suggestFailed.
  ///
  /// In id, this message translates to:
  /// **'Saran gagal dimuat. Ketik arti sendiri.'**
  String get suggestFailed;

  /// No description provided for @suggestTemporaryFailure.
  ///
  /// In id, this message translates to:
  /// **'AI sedang tidak tersedia. Coba lagi atau ketik arti sendiri.'**
  String get suggestTemporaryFailure;

  /// No description provided for @suggestSetupFailure.
  ///
  /// In id, this message translates to:
  /// **'Penyedia AI tidak dapat digunakan. Periksa pengaturannya, atau ketik arti sendiri.'**
  String get suggestSetupFailure;

  /// No description provided for @suggestDailyLimit.
  ///
  /// In id, this message translates to:
  /// **'Batas harian penyedia AI sudah tercapai. Coba lagi besok atau ketik arti sendiri.'**
  String get suggestDailyLimit;

  /// No description provided for @meaningDecoys.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh arti'**
  String get meaningDecoys;

  /// No description provided for @meaningDecoy.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh {number}'**
  String meaningDecoy(int number);

  /// No description provided for @save.
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get save;

  /// No description provided for @saveAndAddAnother.
  ///
  /// In id, this message translates to:
  /// **'Simpan, tambah lagi'**
  String get saveAndAddAnother;

  /// No description provided for @entrySaved.
  ///
  /// In id, this message translates to:
  /// **'{word} tersimpan.'**
  String entrySaved(String word);

  /// No description provided for @discardChangesTitle.
  ///
  /// In id, this message translates to:
  /// **'Buang perubahan?'**
  String get discardChangesTitle;

  /// No description provided for @discardChangesBody.
  ///
  /// In id, this message translates to:
  /// **'Perubahan yang belum disimpan akan hilang.'**
  String get discardChangesBody;

  /// No description provided for @discardChanges.
  ///
  /// In id, this message translates to:
  /// **'Buang'**
  String get discardChanges;

  /// No description provided for @keepEditing.
  ///
  /// In id, this message translates to:
  /// **'Lanjut mengedit'**
  String get keepEditing;

  /// No description provided for @saveError.
  ///
  /// In id, this message translates to:
  /// **'Kata gagal disimpan.'**
  String get saveError;

  /// No description provided for @duplicateEntry.
  ///
  /// In id, this message translates to:
  /// **'Kata ini sudah ada di dek.'**
  String get duplicateEntry;

  /// No description provided for @noEntries.
  ///
  /// In id, this message translates to:
  /// **'Belum ada kata. Tambahkan satu untuk mulai.'**
  String get noEntries;

  /// No description provided for @searchEntries.
  ///
  /// In id, this message translates to:
  /// **'Cari kata'**
  String get searchEntries;

  /// No description provided for @noMatchingEntries.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada kata yang cocok dengan pencarianmu.'**
  String get noMatchingEntries;

  /// No description provided for @review.
  ///
  /// In id, this message translates to:
  /// **'Ulasan'**
  String get review;

  /// No description provided for @startReview.
  ///
  /// In id, this message translates to:
  /// **'Mulai ulasan'**
  String get startReview;

  /// No description provided for @faceKanji.
  ///
  /// In id, this message translates to:
  /// **'kanji'**
  String get faceKanji;

  /// No description provided for @faceReading.
  ///
  /// In id, this message translates to:
  /// **'bacaan'**
  String get faceReading;

  /// No description provided for @faceGloss.
  ///
  /// In id, this message translates to:
  /// **'arti'**
  String get faceGloss;

  /// No description provided for @dictionaryNoMatch.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada di kamus.'**
  String get dictionaryNoMatch;

  /// No description provided for @lookupError.
  ///
  /// In id, this message translates to:
  /// **'Kamus gagal dimuat.'**
  String get lookupError;

  /// No description provided for @dictionaryNotReady.
  ///
  /// In id, this message translates to:
  /// **'Kamus sedang diunduh. Ketik bacaan sendiri dulu.'**
  String get dictionaryNotReady;

  /// No description provided for @dictionaryChecking.
  ///
  /// In id, this message translates to:
  /// **'Memeriksa kamus…'**
  String get dictionaryChecking;

  /// No description provided for @dictionaryDownloading.
  ///
  /// In id, this message translates to:
  /// **'Mengunduh kamus, {received} dari {total} MB'**
  String dictionaryDownloading(String received, String total);

  /// No description provided for @dictionaryCancel.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get dictionaryCancel;

  /// No description provided for @dictionaryPaused.
  ///
  /// In id, this message translates to:
  /// **'Unduhan kamus dijeda.'**
  String get dictionaryPaused;

  /// No description provided for @dictionaryResume.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan'**
  String get dictionaryResume;

  /// No description provided for @dictionaryNotDownloaded.
  ///
  /// In id, this message translates to:
  /// **'Kamus belum diunduh.'**
  String get dictionaryNotDownloaded;

  /// No description provided for @dictionaryDownload.
  ///
  /// In id, this message translates to:
  /// **'Unduh'**
  String get dictionaryDownload;

  /// No description provided for @dictionaryFailed.
  ///
  /// In id, this message translates to:
  /// **'Kamus gagal diunduh.'**
  String get dictionaryFailed;

  /// No description provided for @dictionaryPackTitle.
  ///
  /// In id, this message translates to:
  /// **'Kamus'**
  String get dictionaryPackTitle;

  /// No description provided for @dictionaryPackIntro.
  ///
  /// In id, this message translates to:
  /// **'Untuk mencari bacaan dan arti kata baru. Bisa diganti nanti di Pengaturan.'**
  String get dictionaryPackIntro;

  /// No description provided for @dictionaryPackSwitchHelp.
  ///
  /// In id, this message translates to:
  /// **'Kamus lama tetap bisa dipakai sampai kamus baru siap. Dek dan riwayat ulasan tidak berubah.'**
  String get dictionaryPackSwitchHelp;

  /// No description provided for @dictionaryPackName.
  ///
  /// In id, this message translates to:
  /// **'{pack, select, full{JMdict lengkap} other{JLPT N5–N1}}'**
  String dictionaryPackName(String pack);

  /// No description provided for @dictionaryPackDetails.
  ///
  /// In id, this message translates to:
  /// **'{pack, select, full{Sekitar 295.000 kata, kebanyakan tanpa level JLPT. Memakai 65 MB.} other{Sekitar 8.800 kata untuk ujian JLPT. Memakai 25 MB.}}'**
  String dictionaryPackDetails(String pack);

  /// No description provided for @dictionaryPackKeep.
  ///
  /// In id, this message translates to:
  /// **'Tetap pakai kamus ini'**
  String get dictionaryPackKeep;

  /// No description provided for @attributionTitle.
  ///
  /// In id, this message translates to:
  /// **'Tentang Narai'**
  String get attributionTitle;

  /// No description provided for @attributionJmdict.
  ///
  /// In id, this message translates to:
  /// **'JMdict © Electronic Dictionary Research and Development Group (EDRDG), CC BY-SA 4.0.'**
  String get attributionJmdict;

  /// No description provided for @attributionJlpt.
  ///
  /// In id, this message translates to:
  /// **'Daftar kosakata JLPT © Jonathan Waller (tanos.co.uk), CC BY.'**
  String get attributionJlpt;

  /// No description provided for @attributionFont.
  ///
  /// In id, this message translates to:
  /// **'Zen Old Mincho © 2021, Zen Kaku Gothic New © 2022, Klee One © 2020, dan BIZ UDMincho © 2022 oleh The Zen Old Mincho, Zen Kaku Gothic, Klee, dan BIZ UDMincho Project Authors, SIL Open Font License 1.1.'**
  String get attributionFont;

  /// No description provided for @attributionChanges.
  ///
  /// In id, this message translates to:
  /// **'Data kamus diringkas menjadi kata, bacaan, kelas kata, dan arti singkat. Kamus JLPT hanya memuat kata N5–N1. Perubahan mengikuti lisensi CC BY-SA 4.0.'**
  String get attributionChanges;

  /// No description provided for @jlptLevel.
  ///
  /// In id, this message translates to:
  /// **'JLPT N{level}'**
  String jlptLevel(int level);

  /// No description provided for @posNoun.
  ///
  /// In id, this message translates to:
  /// **'kata benda'**
  String get posNoun;

  /// No description provided for @posVerb.
  ///
  /// In id, this message translates to:
  /// **'kata kerja'**
  String get posVerb;

  /// No description provided for @posAdjective.
  ///
  /// In id, this message translates to:
  /// **'kata sifat'**
  String get posAdjective;

  /// No description provided for @posAdverb.
  ///
  /// In id, this message translates to:
  /// **'kata keterangan'**
  String get posAdverb;

  /// No description provided for @posExpression.
  ///
  /// In id, this message translates to:
  /// **'ungkapan'**
  String get posExpression;

  /// No description provided for @posConjunction.
  ///
  /// In id, this message translates to:
  /// **'konjungsi'**
  String get posConjunction;

  /// No description provided for @posParticle.
  ///
  /// In id, this message translates to:
  /// **'partikel'**
  String get posParticle;

  /// No description provided for @posCounter.
  ///
  /// In id, this message translates to:
  /// **'kata bantu bilangan'**
  String get posCounter;

  /// No description provided for @posPrefix.
  ///
  /// In id, this message translates to:
  /// **'awalan'**
  String get posPrefix;

  /// No description provided for @posSuffix.
  ///
  /// In id, this message translates to:
  /// **'akhiran'**
  String get posSuffix;

  /// No description provided for @posOther.
  ///
  /// In id, this message translates to:
  /// **'lainnya'**
  String get posOther;

  /// No description provided for @roundRecap.
  ///
  /// In id, this message translates to:
  /// **'Ronde {round}'**
  String roundRecap(int round);

  /// No description provided for @roundScore.
  ///
  /// In id, this message translates to:
  /// **'{correct} dari {size} benar'**
  String roundScore(int correct, int size);

  /// No description provided for @averageResponse.
  ///
  /// In id, this message translates to:
  /// **'Rata-rata {seconds} detik per kartu'**
  String averageResponse(String seconds);

  /// No description provided for @remainingCards.
  ///
  /// In id, this message translates to:
  /// **'{count} kartu tersisa'**
  String remainingCards(int count);

  /// No description provided for @nextRound.
  ///
  /// In id, this message translates to:
  /// **'Ronde berikutnya'**
  String get nextRound;

  /// No description provided for @finishReview.
  ///
  /// In id, this message translates to:
  /// **'Akhiri sesi'**
  String get finishReview;

  /// No description provided for @doneReview.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get doneReview;

  /// No description provided for @sessionFinished.
  ///
  /// In id, this message translates to:
  /// **'Sesi selesai'**
  String get sessionFinished;

  /// No description provided for @reviewDailyLimit.
  ///
  /// In id, this message translates to:
  /// **'Batas ulasan harian tercapai.'**
  String get reviewDailyLimit;

  /// No description provided for @sessionProgress.
  ///
  /// In id, this message translates to:
  /// **'{correct} / {total} benar'**
  String sessionProgress(int correct, int total);

  /// No description provided for @gradeAgain.
  ///
  /// In id, this message translates to:
  /// **'Ulangi'**
  String get gradeAgain;

  /// No description provided for @gradeHard.
  ///
  /// In id, this message translates to:
  /// **'Sulit'**
  String get gradeHard;

  /// No description provided for @gradeGood.
  ///
  /// In id, this message translates to:
  /// **'Baik'**
  String get gradeGood;

  /// No description provided for @gradeEasy.
  ///
  /// In id, this message translates to:
  /// **'Mudah'**
  String get gradeEasy;

  /// No description provided for @llmProviders.
  ///
  /// In id, this message translates to:
  /// **'Penyedia AI'**
  String get llmProviders;

  /// No description provided for @llmProvidersEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada penyedia. Tambahkan satu untuk membuat pengecoh arti.'**
  String get llmProvidersEmpty;

  /// No description provided for @addProvider.
  ///
  /// In id, this message translates to:
  /// **'Tambah penyedia'**
  String get addProvider;

  /// No description provided for @editProvider.
  ///
  /// In id, this message translates to:
  /// **'Ubah penyedia'**
  String get editProvider;

  /// No description provided for @deleteEntry.
  ///
  /// In id, this message translates to:
  /// **'Hapus kata'**
  String get deleteEntry;

  /// No description provided for @deleteDeck.
  ///
  /// In id, this message translates to:
  /// **'Hapus dek'**
  String get deleteDeck;

  /// No description provided for @deleteError.
  ///
  /// In id, this message translates to:
  /// **'Gagal menghapus.'**
  String get deleteError;

  /// No description provided for @deleteProvider.
  ///
  /// In id, this message translates to:
  /// **'Hapus penyedia'**
  String get deleteProvider;

  /// No description provided for @providerType.
  ///
  /// In id, this message translates to:
  /// **'Penyedia'**
  String get providerType;

  /// No description provided for @providerTypeCustom.
  ///
  /// In id, this message translates to:
  /// **'Kustom (kompatibel OpenAI)'**
  String get providerTypeCustom;

  /// No description provided for @providerLabel.
  ///
  /// In id, this message translates to:
  /// **'Label'**
  String get providerLabel;

  /// No description provided for @providerBaseUrl.
  ///
  /// In id, this message translates to:
  /// **'URL dasar'**
  String get providerBaseUrl;

  /// No description provided for @providerModel.
  ///
  /// In id, this message translates to:
  /// **'Model bawaan'**
  String get providerModel;

  /// No description provided for @providerApiKey.
  ///
  /// In id, this message translates to:
  /// **'Kunci API'**
  String get providerApiKey;

  /// No description provided for @providerApiKeyHint.
  ///
  /// In id, this message translates to:
  /// **'Disimpan di Keychain/Keystore sistem.'**
  String get providerApiKeyHint;

  /// No description provided for @providerApiKeySet.
  ///
  /// In id, this message translates to:
  /// **'Kunci tersimpan. Biarkan kosong untuk mempertahankannya.'**
  String get providerApiKeySet;

  /// No description provided for @providerDailyTokenCap.
  ///
  /// In id, this message translates to:
  /// **'Batas token harian'**
  String get providerDailyTokenCap;

  /// No description provided for @providerDailyCostCap.
  ///
  /// In id, this message translates to:
  /// **'Batas biaya harian (USD)'**
  String get providerDailyCostCap;

  /// No description provided for @providerCostCapHint.
  ///
  /// In id, this message translates to:
  /// **'Perkiraan dari harga model bawaan.'**
  String get providerCostCapHint;

  /// No description provided for @providerNoCostCap.
  ///
  /// In id, this message translates to:
  /// **'Harga model ini tidak diketahui, jadi tidak ada batas dolar. Gunakan batas token.'**
  String get providerNoCostCap;

  /// No description provided for @providerCostCapRemoved.
  ///
  /// In id, this message translates to:
  /// **'Menyimpan akan menghapus batas dolar. Atur batas token harian.'**
  String get providerCostCapRemoved;

  /// No description provided for @costCapUnchecked.
  ///
  /// In id, this message translates to:
  /// **'Batas dolar tidak bisa diperiksa untuk model ini. Atur batas token harian.'**
  String get costCapUnchecked;

  /// No description provided for @providerPriority.
  ///
  /// In id, this message translates to:
  /// **'Prioritas (kecil lebih dulu)'**
  String get providerPriority;

  /// No description provided for @providerEnabled.
  ///
  /// In id, this message translates to:
  /// **'Aktif'**
  String get providerEnabled;

  /// No description provided for @providerSaveError.
  ///
  /// In id, this message translates to:
  /// **'Penyedia gagal disimpan.'**
  String get providerSaveError;

  /// No description provided for @aiConsentTitle.
  ///
  /// In id, this message translates to:
  /// **'Izinkan AI?'**
  String get aiConsentTitle;

  /// No description provided for @aiConsentBody.
  ///
  /// In id, this message translates to:
  /// **'Dengan menyetujui, kata, bacaan, arti, kelas kata, dan beberapa jawaban dari dek yang sama akan dikirim ke {provider} untuk membuat saran dan pengecoh. Tidak ada data lain yang dikirim. Kamu bisa mencabut izin ini kapan saja.'**
  String aiConsentBody(String provider);

  /// No description provided for @aiConsentAgree.
  ///
  /// In id, this message translates to:
  /// **'Setuju'**
  String get aiConsentAgree;

  /// No description provided for @aiConsentDecline.
  ///
  /// In id, this message translates to:
  /// **'Tidak sekarang'**
  String get aiConsentDecline;

  /// No description provided for @aiConsentGranted.
  ///
  /// In id, this message translates to:
  /// **'Izin AI diberikan.'**
  String get aiConsentGranted;

  /// No description provided for @aiConsentRevoked.
  ///
  /// In id, this message translates to:
  /// **'Izin AI dicabut.'**
  String get aiConsentRevoked;

  /// No description provided for @grantAiConsent.
  ///
  /// In id, this message translates to:
  /// **'Izinkan'**
  String get grantAiConsent;

  /// No description provided for @revokeAiConsent.
  ///
  /// In id, this message translates to:
  /// **'Cabut izin'**
  String get revokeAiConsent;

  /// No description provided for @invalidProvider.
  ///
  /// In id, this message translates to:
  /// **'Isi label, model, dan URL dasar. Batas harus lebih dari nol.'**
  String get invalidProvider;

  /// No description provided for @insecureBaseUrl.
  ///
  /// In id, this message translates to:
  /// **'Gunakan alamat https://. http:// hanya boleh untuk localhost dan jaringan pribadi.'**
  String get insecureBaseUrl;

  /// No description provided for @noApiKey.
  ///
  /// In id, this message translates to:
  /// **'Tambahkan kunci API dulu.'**
  String get noApiKey;

  /// No description provided for @testConnection.
  ///
  /// In id, this message translates to:
  /// **'Uji koneksi'**
  String get testConnection;

  /// No description provided for @connectionOk.
  ///
  /// In id, this message translates to:
  /// **'Koneksi berhasil: {reply}'**
  String connectionOk(String reply);

  /// No description provided for @connectionFailed.
  ///
  /// In id, this message translates to:
  /// **'Koneksi gagal: {error}'**
  String connectionFailed(String error);

  /// No description provided for @usageTokensToday.
  ///
  /// In id, this message translates to:
  /// **'{tokens} token hari ini'**
  String usageTokensToday(String tokens);

  /// No description provided for @usageToday.
  ///
  /// In id, this message translates to:
  /// **'{tokens} token hari ini, sekitar {cost}'**
  String usageToday(String tokens, String cost);

  /// No description provided for @dailyCapReached.
  ///
  /// In id, this message translates to:
  /// **'Batas harian tercapai. Permintaan AI bisa dilanjutkan besok.'**
  String get dailyCapReached;

  /// No description provided for @taskRouting.
  ///
  /// In id, this message translates to:
  /// **'Penyedia per tugas'**
  String get taskRouting;

  /// No description provided for @taskRoutingHelp.
  ///
  /// In id, this message translates to:
  /// **'Pilih penyedia untuk tiap tugas. Biarkan model kosong untuk memakai bawaan penyedia; model verifikasi yang lebih murah disarankan.'**
  String get taskRoutingHelp;

  /// No description provided for @routeAutomatic.
  ///
  /// In id, this message translates to:
  /// **'Otomatis'**
  String get routeAutomatic;

  /// No description provided for @routeProvider.
  ///
  /// In id, this message translates to:
  /// **'Penyedia'**
  String get routeProvider;

  /// No description provided for @routeModel.
  ///
  /// In id, this message translates to:
  /// **'Model (opsional)'**
  String get routeModel;

  /// No description provided for @taskDecoys.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh'**
  String get taskDecoys;

  /// No description provided for @taskVerify.
  ///
  /// In id, this message translates to:
  /// **'Verifikasi'**
  String get taskVerify;

  /// No description provided for @taskEnrich.
  ///
  /// In id, this message translates to:
  /// **'Saran'**
  String get taskEnrich;

  /// No description provided for @settings.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan'**
  String get settings;

  /// No description provided for @theme.
  ///
  /// In id, this message translates to:
  /// **'Tema'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In id, this message translates to:
  /// **'Sistem'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In id, this message translates to:
  /// **'Terang'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In id, this message translates to:
  /// **'Gelap'**
  String get themeDark;

  /// No description provided for @questionFont.
  ///
  /// In id, this message translates to:
  /// **'Huruf soal'**
  String get questionFont;

  /// No description provided for @questionFontMincho.
  ///
  /// In id, this message translates to:
  /// **'Mincho'**
  String get questionFontMincho;

  /// No description provided for @questionFontGothic.
  ///
  /// In id, this message translates to:
  /// **'Gothic'**
  String get questionFontGothic;

  /// No description provided for @questionFontTextbook.
  ///
  /// In id, this message translates to:
  /// **'Buku teks'**
  String get questionFontTextbook;

  /// No description provided for @autoAdvance.
  ///
  /// In id, this message translates to:
  /// **'Lanjut otomatis saat benar'**
  String get autoAdvance;

  /// No description provided for @autoAdvanceHelp.
  ///
  /// In id, this message translates to:
  /// **'Kartu berikutnya muncul sesaat kemudian. Jawaban salah tetap menunggu tombol Berikutnya.'**
  String get autoAdvanceHelp;

  /// No description provided for @exportBackup.
  ///
  /// In id, this message translates to:
  /// **'Ekspor cadangan'**
  String get exportBackup;

  /// No description provided for @importBackup.
  ///
  /// In id, this message translates to:
  /// **'Impor cadangan'**
  String get importBackup;

  /// No description provided for @backupExported.
  ///
  /// In id, this message translates to:
  /// **'Cadangan tersimpan.'**
  String get backupExported;

  /// No description provided for @backupExportError.
  ///
  /// In id, this message translates to:
  /// **'Cadangan gagal diekspor.'**
  String get backupExportError;

  /// No description provided for @backupImported.
  ///
  /// In id, this message translates to:
  /// **'Cadangan dipulihkan.'**
  String get backupImported;

  /// No description provided for @backupImportError.
  ///
  /// In id, this message translates to:
  /// **'Gagal mengimpor cadangan.'**
  String get backupImportError;

  /// No description provided for @backupInvalidFile.
  ///
  /// In id, this message translates to:
  /// **'Berkas ini bukan cadangan Narai yang valid.'**
  String get backupInvalidFile;

  /// No description provided for @backupVersionMismatch.
  ///
  /// In id, this message translates to:
  /// **'Versi skema cadangan {found} tidak didukung. Aplikasi ini memakai versi {supported}.'**
  String backupVersionMismatch(int found, int supported);

  /// No description provided for @backupImportConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Pulihkan cadangan?'**
  String get backupImportConfirmTitle;

  /// No description provided for @backupImportConfirmBody.
  ///
  /// In id, this message translates to:
  /// **'Ini menggantikan semua dek, kata, kartu, ulasan, dan pengaturan saat ini. Kunci API tidak ada di cadangan dan harus dimasukkan lagi.'**
  String get backupImportConfirmBody;

  /// No description provided for @decreaseNumber.
  ///
  /// In id, this message translates to:
  /// **'Kurangi: {label}'**
  String decreaseNumber(String label);

  /// No description provided for @increaseNumber.
  ///
  /// In id, this message translates to:
  /// **'Tambah: {label}'**
  String increaseNumber(String label);

  /// No description provided for @closeReview.
  ///
  /// In id, this message translates to:
  /// **'Tutup ulasan'**
  String get closeReview;

  /// No description provided for @comesBack.
  ///
  /// In id, this message translates to:
  /// **'Muncul lagi di akhir ronde'**
  String get comesBack;

  /// No description provided for @cardPaused.
  ///
  /// In id, this message translates to:
  /// **'Kartu ini dijeda sampai katanya diedit'**
  String get cardPaused;

  /// No description provided for @roundPosition.
  ///
  /// In id, this message translates to:
  /// **'Kartu ke-{position} dari {total} di ronde ini, {correct} benar'**
  String roundPosition(int position, int total, int correct);

  /// No description provided for @allCardsDone.
  ///
  /// In id, this message translates to:
  /// **'Semua kartu selesai'**
  String get allCardsDone;

  /// No description provided for @missedWords.
  ///
  /// In id, this message translates to:
  /// **'{count} kata yang tadi salah'**
  String missedWords(int count);

  /// No description provided for @yourChoice.
  ///
  /// In id, this message translates to:
  /// **'Pilihanmu'**
  String get yourChoice;

  /// No description provided for @sessionResults.
  ///
  /// In id, this message translates to:
  /// **'Hasil sesi'**
  String get sessionResults;

  /// No description provided for @averageTime.
  ///
  /// In id, this message translates to:
  /// **'Rata-rata {seconds} detik'**
  String averageTime(String seconds);

  /// No description provided for @reviewCards.
  ///
  /// In id, this message translates to:
  /// **'Ulas {count} kartu'**
  String reviewCards(int count);

  /// No description provided for @dueToday.
  ///
  /// In id, this message translates to:
  /// **'{count} kartu untuk diulas hari ini'**
  String dueToday(int count);

  /// No description provided for @nothingToday.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada kartu hari ini'**
  String get nothingToday;

  /// No description provided for @deckSummary.
  ///
  /// In id, this message translates to:
  /// **'{count} kata, arti dalam {language, select, id{bahasa Indonesia} other{bahasa Inggris}}'**
  String deckSummary(int count, String language);

  /// No description provided for @coverAnswers.
  ///
  /// In id, this message translates to:
  /// **'Geser, tutup semua jawaban'**
  String get coverAnswers;

  /// No description provided for @showAnswer.
  ///
  /// In id, this message translates to:
  /// **'Lihat jawaban {word}'**
  String showAnswer(String word);

  /// No description provided for @hideAnswer.
  ///
  /// In id, this message translates to:
  /// **'Tutup jawaban {word}'**
  String hideAnswer(String word);

  /// No description provided for @closeSearch.
  ///
  /// In id, this message translates to:
  /// **'Tutup pencarian'**
  String get closeSearch;

  /// No description provided for @wordHint.
  ///
  /// In id, this message translates to:
  /// **'Tulis katanya'**
  String get wordHint;

  /// No description provided for @readingHint.
  ///
  /// In id, this message translates to:
  /// **'Tulis bacaannya'**
  String get readingHint;

  /// No description provided for @readingAutomatic.
  ///
  /// In id, this message translates to:
  /// **'Terisi otomatis'**
  String get readingAutomatic;

  /// No description provided for @moreMatches.
  ///
  /// In id, this message translates to:
  /// **'Tampilkan {count} lagi'**
  String moreMatches(int count);

  /// No description provided for @glossHint.
  ///
  /// In id, this message translates to:
  /// **'Tulis artinya'**
  String get glossHint;

  /// No description provided for @glossLanguageHelp.
  ///
  /// In id, this message translates to:
  /// **'Dalam {language, select, id{bahasa Indonesia} other{bahasa Inggris}}'**
  String glossLanguageHelp(String language);

  /// No description provided for @dictionaryHint.
  ///
  /// In id, this message translates to:
  /// **'Kamus: {definition}'**
  String dictionaryHint(String definition);

  /// No description provided for @aiSuggestion.
  ///
  /// In id, this message translates to:
  /// **'Saran AI'**
  String get aiSuggestion;

  /// No description provided for @exampleLabel.
  ///
  /// In id, this message translates to:
  /// **'contoh'**
  String get exampleLabel;

  /// No description provided for @partOfSpeechUnset.
  ///
  /// In id, this message translates to:
  /// **'belum diisi'**
  String get partOfSpeechUnset;

  /// No description provided for @decoysAutomatic.
  ///
  /// In id, this message translates to:
  /// **'Dibuat otomatis'**
  String get decoysAutomatic;

  /// No description provided for @decoyPoolsHelp.
  ///
  /// In id, this message translates to:
  /// **'Pilihan salah yang muncul saat ulasan. Ketuk untuk mengubahnya.'**
  String get decoyPoolsHelp;

  /// No description provided for @decoyOf.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh {face} {number}'**
  String decoyOf(String face, int number);

  /// No description provided for @regeneratePoolOf.
  ///
  /// In id, this message translates to:
  /// **'Buat ulang pengecoh {face}'**
  String regeneratePoolOf(String face);

  /// No description provided for @deleteTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus {name}?'**
  String deleteTitle(String name);

  /// No description provided for @deleteEntryBody.
  ///
  /// In id, this message translates to:
  /// **'Kartu, pengecoh, dan riwayat ulasannya ikut dihapus permanen.'**
  String get deleteEntryBody;

  /// No description provided for @deleteDeckBody.
  ///
  /// In id, this message translates to:
  /// **'{count} kata di dalamnya dan riwayat ulasannya ikut dihapus permanen. Untuk menyimpan salinan, ekspor cadangan di Pengaturan dulu.'**
  String deleteDeckBody(int count);

  /// No description provided for @decoysNotMade.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh tidak cukup. Kamu bisa menulisnya sendiri.'**
  String get decoysNotMade;

  /// No description provided for @deckDirections.
  ///
  /// In id, this message translates to:
  /// **'Arah soal'**
  String get deckDirections;

  /// No description provided for @directionCorner.
  ///
  /// In id, this message translates to:
  /// **'soal, lalu jawaban'**
  String get directionCorner;

  /// No description provided for @directionLabel.
  ///
  /// In id, this message translates to:
  /// **'{prompt} ke {answer}'**
  String directionLabel(String prompt, String answer);

  /// No description provided for @directionsHelp.
  ///
  /// In id, this message translates to:
  /// **'Soal dari arti baru muncul setelah kamu mulai hafal katanya.'**
  String get directionsHelp;

  /// No description provided for @deckLanguageFixed.
  ///
  /// In id, this message translates to:
  /// **'Arti dalam {language, select, id{bahasa Indonesia} other{bahasa Inggris}}. Untuk bahasa lain, buat dek baru.'**
  String deckLanguageFixed(String language);

  /// No description provided for @decoysStillMissing.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh dibuat ulang. Sebagian kata masih kekurangan pengecoh.'**
  String get decoysStillMissing;

  /// No description provided for @reviewAllDecks.
  ///
  /// In id, this message translates to:
  /// **'Ulasan di semua dek'**
  String get reviewAllDecks;

  /// No description provided for @reminderRefused.
  ///
  /// In id, this message translates to:
  /// **'Pengingat dimatikan lagi. Izinkan notifikasi Narai di pengaturan ponsel dulu.'**
  String get reminderRefused;

  /// No description provided for @switchOn.
  ///
  /// In id, this message translates to:
  /// **'Nyala'**
  String get switchOn;

  /// No description provided for @switchOff.
  ///
  /// In id, this message translates to:
  /// **'Mati'**
  String get switchOff;

  /// No description provided for @appLanguage.
  ///
  /// In id, this message translates to:
  /// **'Bahasa aplikasi'**
  String get appLanguage;

  /// No description provided for @questionFontPending.
  ///
  /// In id, this message translates to:
  /// **'Mincho diunduh bersama kamus. Sampai selesai, font sistem yang dipakai.'**
  String get questionFontPending;

  /// No description provided for @providersHelp.
  ///
  /// In id, this message translates to:
  /// **'Dicoba berurutan. Kalau yang pertama gagal, Narai memakai yang berikutnya.'**
  String get providersHelp;

  /// No description provided for @providersPrivacy.
  ///
  /// In id, this message translates to:
  /// **'Yang dikirim hanya kata, bacaan, arti, kelas kata, dan beberapa jawaban dari dek yang sama. Kunci API disimpan di ponselmu.'**
  String get providersPrivacy;

  /// No description provided for @providerOrder.
  ///
  /// In id, this message translates to:
  /// **'Urutan {number}'**
  String providerOrder(int number);

  /// No description provided for @providerInactive.
  ///
  /// In id, this message translates to:
  /// **'Nonaktif, jadi tidak dipakai'**
  String get providerInactive;

  /// No description provided for @providerNotAllowed.
  ///
  /// In id, this message translates to:
  /// **'Belum diizinkan, jadi belum dipakai'**
  String get providerNotAllowed;

  /// No description provided for @edit.
  ///
  /// In id, this message translates to:
  /// **'Ubah'**
  String get edit;

  /// No description provided for @deleteProviderBody.
  ///
  /// In id, this message translates to:
  /// **'Kunci API dan catatan penggunaannya ikut dihapus.'**
  String get deleteProviderBody;

  /// No description provided for @usageTodayUnder.
  ///
  /// In id, this message translates to:
  /// **'{tokens} token hari ini, di bawah {cost}'**
  String usageTodayUnder(String tokens, String cost);

  /// No description provided for @dictionaryPackSize.
  ///
  /// In id, this message translates to:
  /// **'{pack, select, full{26 MB} other{25 MB}}'**
  String dictionaryPackSize(String pack);

  /// No description provided for @dictionaryPackChoose.
  ///
  /// In id, this message translates to:
  /// **'Pilih kamus'**
  String get dictionaryPackChoose;

  /// No description provided for @welcomeMeaning.
  ///
  /// In id, this message translates to:
  /// **'kebiasaan'**
  String get welcomeMeaning;

  /// No description provided for @welcomeLanguage.
  ///
  /// In id, this message translates to:
  /// **'Pilih bahasa aplikasi. Bisa diganti nanti di Pengaturan.'**
  String get welcomeLanguage;

  /// No description provided for @welcomeNext.
  ///
  /// In id, this message translates to:
  /// **'Lanjut'**
  String get welcomeNext;

  /// No description provided for @firstDeckTitle.
  ///
  /// In id, this message translates to:
  /// **'Buat dek pertamamu'**
  String get firstDeckTitle;

  /// No description provided for @firstDeckHelp.
  ///
  /// In id, this message translates to:
  /// **'Kamu bisa mulai menambah kata sambil menunggu kamus.'**
  String get firstDeckHelp;

  /// No description provided for @deckNameHint.
  ///
  /// In id, this message translates to:
  /// **'Misalnya JLPT N5'**
  String get deckNameHint;

  /// No description provided for @openAnswers.
  ///
  /// In id, this message translates to:
  /// **'Geser, buka semua jawaban'**
  String get openAnswers;

  /// No description provided for @slideSheet.
  ///
  /// In id, this message translates to:
  /// **'Geser'**
  String get slideSheet;

  /// No description provided for @slideSheetHint.
  ///
  /// In id, this message translates to:
  /// **'atau per kata'**
  String get slideSheetHint;

  /// No description provided for @editEntryOf.
  ///
  /// In id, this message translates to:
  /// **'Ubah {word}'**
  String editEntryOf(String word);

  /// No description provided for @reportProblem.
  ///
  /// In id, this message translates to:
  /// **'Laporkan masalah'**
  String get reportProblem;

  /// No description provided for @reportDescription.
  ///
  /// In id, this message translates to:
  /// **'Apa yang terjadi?'**
  String get reportDescription;

  /// No description provided for @reportDetails.
  ///
  /// In id, this message translates to:
  /// **'Detail teknis'**
  String get reportDetails;

  /// No description provided for @reportDetailsHelp.
  ///
  /// In id, this message translates to:
  /// **'Detail ini membantu kami mencari penyebabnya. Isinya bisa memuat kata dari dekmu. Hapus apa pun yang tidak ingin kamu kirim.'**
  String get reportDetailsHelp;

  /// No description provided for @reportHelp.
  ///
  /// In id, this message translates to:
  /// **'\"Kirim\" membuka aplikasi emailmu. Kamu juga bisa menyalin laporan ini dan mengirimnya ke {address}.'**
  String reportHelp(String address);

  /// No description provided for @reportCopy.
  ///
  /// In id, this message translates to:
  /// **'Salin laporan'**
  String get reportCopy;

  /// No description provided for @reportSend.
  ///
  /// In id, this message translates to:
  /// **'Kirim'**
  String get reportSend;

  /// No description provided for @reportCopied.
  ///
  /// In id, this message translates to:
  /// **'Laporan disalin.'**
  String get reportCopied;

  /// No description provided for @reportNoEmailApp.
  ///
  /// In id, this message translates to:
  /// **'Aplikasi email tidak bisa dibuka. Salin saja laporannya.'**
  String get reportNoEmailApp;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
