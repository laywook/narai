// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'Narai';

  @override
  String get decksTitle => 'Dek';

  @override
  String get createDeck => 'Buat dek';

  @override
  String get deckName => 'Nama dek';

  @override
  String get glossLanguage => 'Arti ditulis dalam bahasa';

  @override
  String get languageIndonesian => 'Indonesia';

  @override
  String get languageEnglish => 'Inggris';

  @override
  String get deckLanguageLocked =>
      'Bahasa ini tidak bisa diganti setelah dek dibuat.';

  @override
  String entriesCount(int count) {
    return '$count kata';
  }

  @override
  String get deckSettings => 'Pengaturan dek';

  @override
  String get newEntriesPerDay => 'Kata baru per hari';

  @override
  String get reviewsPerDay => 'Kartu per hari';

  @override
  String get roundSize => 'Kartu per ronde';

  @override
  String get leechThreshold => 'Batas lupa per kartu';

  @override
  String get unlockStability => 'Soal arti setelah (hari)';

  @override
  String get dayBoundary => 'Hari dimulai pukul';

  @override
  String get reminders => 'Pengingat harian';

  @override
  String get reminderTime => 'Waktu pengingat';

  @override
  String get deckSaveError => 'Dek gagal disimpan.';

  @override
  String get settingsSaveError => 'Pengaturan gagal disimpan.';

  @override
  String get selectDirection => 'Biarkan setidaknya satu arah aktif.';

  @override
  String get answerPrompt => 'Pilih arti yang benar';

  @override
  String get answerPromptReading => 'Pilih bacaan yang benar';

  @override
  String get answerPromptKanji => 'Pilih kanji yang benar';

  @override
  String get next => 'Berikutnya';

  @override
  String get correct => 'Benar';

  @override
  String get wrongAnswer => 'Salah';

  @override
  String incorrect(String answer) {
    return 'Salah. Jawaban yang benar: $answer';
  }

  @override
  String get noCardsDue => 'Tidak ada kartu untuk diulas.';

  @override
  String get reportDecoy => 'Laporkan pengecoh ini';

  @override
  String get decoyReported => 'Pengecoh dihapus dan kumpulan diisi ulang.';

  @override
  String get decoyReportError => 'Pengecoh gagal dilaporkan.';

  @override
  String get regenerateDecoys => 'Buat ulang semua pengecoh';

  @override
  String get decoyPoolFailed => 'Sebagian pengecoh gagal dibuat.';

  @override
  String get decoysRegenerated => 'Pengecoh dibuat ulang.';

  @override
  String get regenerateError => 'Pengecoh gagal dibuat ulang.';

  @override
  String get replaceManualTitle => 'Ganti pengecoh ini?';

  @override
  String get replaceManualBody =>
      'Kumpulan ini ditandai sebagai hasil suntinganmu. Membuat ulang akan mengganti pengecohnya.';

  @override
  String get replaceManual => 'Ganti';

  @override
  String get aiDecoysWorking => 'Meminta pengecoh yang lebih baik dari AI…';

  @override
  String get aiDecoysNoReply =>
      'AI tidak memberi pengecoh yang bisa dipakai, jadi pengecoh luring ini dipertahankan.';

  @override
  String aiDecoysRejected(String items) {
    return 'Terlalu sedikit pengecoh AI yang bisa dipakai, jadi pengecoh luring ini dipertahankan. Ditolak: $items.';
  }

  @override
  String get rejectedDuplicate => 'berulang atau pernah dilaporkan';

  @override
  String get rejectedScript => 'aksara salah';

  @override
  String get rejectedLength => 'panjang tidak sesuai';

  @override
  String get rejectedMeanings => 'terlalu banyak makna';

  @override
  String get rejectedOverlap => 'terlalu mirip jawaban';

  @override
  String get rejectedAlsoCorrect => 'bisa juga benar';

  @override
  String decoysRejected(String items) {
    return 'Tidak disimpan: $items. Pengecoh harus berbeda dari jawaban dan pengecoh lain, dengan panjang dan aksara yang mirip.';
  }

  @override
  String get decoysIncomplete =>
      'Tersimpan. Kata ini tidak muncul di sebagian ulasan sampai setiap set punya tiga pengecoh.';

  @override
  String reviewCount(int count) {
    return '$count ulasan tersimpan';
  }

  @override
  String get loadError => 'Kartu gagal dimuat.';

  @override
  String get retry => 'Coba lagi';

  @override
  String get addEntry => 'Tambah kata';

  @override
  String get editEntry => 'Ubah kata';

  @override
  String get exampleSentence => 'Contoh kalimat';

  @override
  String get exampleTranslation => 'Terjemahan contoh';

  @override
  String get partOfSpeechHelp => 'Tag kamus dipisah koma, misalnya n, v1.';

  @override
  String get decoyPools => 'Pengecoh';

  @override
  String get regeneratePool => 'Buat ulang';

  @override
  String get reading => 'Bacaan';

  @override
  String get writingType => 'Jenis tulisan';

  @override
  String get writingTypeKanji => 'Kanji';

  @override
  String get writingTypeKana => 'Biasanya kana';

  @override
  String get writingTypeKatakana => 'Katakana';

  @override
  String get kanjiDirections => 'Pelajari juga arah kanji';

  @override
  String get partOfSpeech => 'Kelas kata';

  @override
  String get gloss => 'Arti';

  @override
  String get suggestWithAi => 'Saran dengan AI';

  @override
  String get useSuggestion => 'Pakai saran';

  @override
  String get suggestFailed => 'Saran gagal dimuat. Ketik arti sendiri.';

  @override
  String get suggestTemporaryFailure =>
      'AI sedang tidak tersedia. Coba lagi atau ketik arti sendiri.';

  @override
  String get suggestSetupFailure =>
      'Penyedia AI tidak dapat digunakan. Periksa pengaturannya, atau ketik arti sendiri.';

  @override
  String get suggestDailyLimit =>
      'Batas harian penyedia AI sudah tercapai. Coba lagi besok atau ketik arti sendiri.';

  @override
  String get meaningDecoys => 'Pengecoh arti';

  @override
  String meaningDecoy(int number) {
    return 'Pengecoh $number';
  }

  @override
  String get save => 'Simpan';

  @override
  String get saveAndAddAnother => 'Simpan, tambah lagi';

  @override
  String entrySaved(String word) {
    return '$word tersimpan.';
  }

  @override
  String get discardChangesTitle => 'Buang perubahan?';

  @override
  String get discardChangesBody => 'Perubahan yang belum disimpan akan hilang.';

  @override
  String get discardChanges => 'Buang';

  @override
  String get keepEditing => 'Lanjut mengedit';

  @override
  String get saveError => 'Kata gagal disimpan.';

  @override
  String get duplicateEntry => 'Kata ini sudah ada di dek.';

  @override
  String get noEntries => 'Belum ada kata. Tambahkan satu untuk mulai.';

  @override
  String get searchEntries => 'Cari kata';

  @override
  String get noMatchingEntries =>
      'Tidak ada kata yang cocok dengan pencarianmu.';

  @override
  String get review => 'Ulasan';

  @override
  String get startReview => 'Mulai ulasan';

  @override
  String get faceKanji => 'kanji';

  @override
  String get faceReading => 'bacaan';

  @override
  String get faceGloss => 'arti';

  @override
  String get dictionaryNoMatch => 'Tidak ada di kamus.';

  @override
  String get lookupError => 'Kamus gagal dimuat.';

  @override
  String get dictionaryNotReady =>
      'Kamus sedang diunduh. Ketik bacaan sendiri dulu.';

  @override
  String get dictionaryChecking => 'Memeriksa kamus…';

  @override
  String dictionaryDownloading(String received, String total) {
    return 'Mengunduh kamus, $received dari $total MB';
  }

  @override
  String get dictionaryCancel => 'Batal';

  @override
  String get dictionaryPaused => 'Unduhan kamus dijeda.';

  @override
  String get dictionaryResume => 'Lanjutkan';

  @override
  String get dictionaryNotDownloaded => 'Kamus belum diunduh.';

  @override
  String get dictionaryDownload => 'Unduh';

  @override
  String get dictionaryFailed => 'Kamus gagal diunduh.';

  @override
  String get dictionaryPackTitle => 'Kamus';

  @override
  String get dictionaryPackIntro =>
      'Untuk mencari bacaan dan arti kata baru. Bisa diganti nanti di Pengaturan.';

  @override
  String get dictionaryPackSwitchHelp =>
      'Kamus lama tetap bisa dipakai sampai kamus baru siap. Dek dan riwayat ulasan tidak berubah.';

  @override
  String dictionaryPackName(String pack) {
    String _temp0 = intl.Intl.selectLogic(pack, {
      'full': 'JMdict lengkap',
      'other': 'JLPT N5–N1',
    });
    return '$_temp0';
  }

  @override
  String dictionaryPackDetails(String pack) {
    String _temp0 = intl.Intl.selectLogic(pack, {
      'full':
          'Sekitar 295.000 kata, kebanyakan tanpa level JLPT. Memakai 65 MB.',
      'other': 'Sekitar 8.800 kata untuk ujian JLPT. Memakai 25 MB.',
    });
    return '$_temp0';
  }

  @override
  String get dictionaryPackKeep => 'Tetap pakai kamus ini';

  @override
  String get attributionTitle => 'Tentang Narai';

  @override
  String get attributionJmdict =>
      'JMdict © Electronic Dictionary Research and Development Group (EDRDG), CC BY-SA 4.0.';

  @override
  String get attributionJlpt =>
      'Daftar kosakata JLPT © Jonathan Waller (tanos.co.uk), CC BY.';

  @override
  String get attributionFont =>
      'Zen Old Mincho © 2021, Zen Kaku Gothic New © 2022, Klee One © 2020, dan BIZ UDMincho © 2022 oleh The Zen Old Mincho, Zen Kaku Gothic, Klee, dan BIZ UDMincho Project Authors, SIL Open Font License 1.1.';

  @override
  String get attributionChanges =>
      'Data kamus diringkas menjadi kata, bacaan, kelas kata, dan arti singkat. Kamus JLPT hanya memuat kata N5–N1. Perubahan mengikuti lisensi CC BY-SA 4.0.';

  @override
  String jlptLevel(int level) {
    return 'JLPT N$level';
  }

  @override
  String get posNoun => 'kata benda';

  @override
  String get posVerb => 'kata kerja';

  @override
  String get posAdjective => 'kata sifat';

  @override
  String get posAdverb => 'kata keterangan';

  @override
  String get posExpression => 'ungkapan';

  @override
  String get posConjunction => 'konjungsi';

  @override
  String get posParticle => 'partikel';

  @override
  String get posCounter => 'kata bantu bilangan';

  @override
  String get posPrefix => 'awalan';

  @override
  String get posSuffix => 'akhiran';

  @override
  String get posOther => 'lainnya';

  @override
  String roundRecap(int round) {
    return 'Ronde $round';
  }

  @override
  String roundScore(int correct, int size) {
    return '$correct dari $size benar';
  }

  @override
  String averageResponse(String seconds) {
    return 'Rata-rata $seconds detik per kartu';
  }

  @override
  String remainingCards(int count) {
    return '$count kartu tersisa';
  }

  @override
  String get nextRound => 'Ronde berikutnya';

  @override
  String get finishReview => 'Akhiri sesi';

  @override
  String get doneReview => 'Selesai';

  @override
  String get sessionFinished => 'Sesi selesai';

  @override
  String get reviewDailyLimit => 'Batas ulasan harian tercapai.';

  @override
  String sessionProgress(int correct, int total) {
    return '$correct / $total benar';
  }

  @override
  String get gradeAgain => 'Ulangi';

  @override
  String get gradeHard => 'Sulit';

  @override
  String get gradeGood => 'Baik';

  @override
  String get gradeEasy => 'Mudah';

  @override
  String get llmProviders => 'Penyedia AI';

  @override
  String get llmProvidersEmpty =>
      'Belum ada penyedia. Tambahkan satu untuk membuat pengecoh arti.';

  @override
  String get addProvider => 'Tambah penyedia';

  @override
  String get editProvider => 'Ubah penyedia';

  @override
  String get deleteEntry => 'Hapus kata';

  @override
  String get deleteDeck => 'Hapus dek';

  @override
  String get deleteError => 'Gagal menghapus.';

  @override
  String get deleteProvider => 'Hapus penyedia';

  @override
  String get providerType => 'Penyedia';

  @override
  String get providerTypeCustom => 'Kustom (kompatibel OpenAI)';

  @override
  String get providerLabel => 'Label';

  @override
  String get providerBaseUrl => 'URL dasar';

  @override
  String get providerModel => 'Model bawaan';

  @override
  String get providerApiKey => 'Kunci API';

  @override
  String get providerApiKeyHint => 'Disimpan di Keychain/Keystore sistem.';

  @override
  String get providerApiKeySet =>
      'Kunci tersimpan. Biarkan kosong untuk mempertahankannya.';

  @override
  String get providerDailyTokenCap => 'Batas token harian';

  @override
  String get providerDailyCostCap => 'Batas biaya harian (USD)';

  @override
  String get providerCostCapHint => 'Perkiraan dari harga model bawaan.';

  @override
  String get providerNoCostCap =>
      'Harga model ini tidak diketahui, jadi tidak ada batas dolar. Gunakan batas token.';

  @override
  String get providerCostCapRemoved =>
      'Menyimpan akan menghapus batas dolar. Atur batas token harian.';

  @override
  String get costCapUnchecked =>
      'Batas dolar tidak bisa diperiksa untuk model ini. Atur batas token harian.';

  @override
  String get providerPriority => 'Prioritas (kecil lebih dulu)';

  @override
  String get providerEnabled => 'Aktif';

  @override
  String get providerSaveError => 'Penyedia gagal disimpan.';

  @override
  String get aiConsentTitle => 'Izinkan AI?';

  @override
  String aiConsentBody(String provider) {
    return 'Dengan menyetujui, kata, bacaan, arti, kelas kata, dan beberapa jawaban dari dek yang sama akan dikirim ke $provider untuk membuat saran dan pengecoh. Tidak ada data lain yang dikirim. Kamu bisa mencabut izin ini kapan saja.';
  }

  @override
  String get aiConsentAgree => 'Setuju';

  @override
  String get aiConsentDecline => 'Tidak sekarang';

  @override
  String get aiConsentGranted => 'Izin AI diberikan.';

  @override
  String get aiConsentRevoked => 'Izin AI dicabut.';

  @override
  String get grantAiConsent => 'Izinkan';

  @override
  String get revokeAiConsent => 'Cabut izin';

  @override
  String get invalidProvider =>
      'Isi label, model, dan URL dasar. Batas harus lebih dari nol.';

  @override
  String get insecureBaseUrl =>
      'Gunakan alamat https://. http:// hanya boleh untuk localhost dan jaringan pribadi.';

  @override
  String get noApiKey => 'Tambahkan kunci API dulu.';

  @override
  String get testConnection => 'Uji koneksi';

  @override
  String connectionOk(String reply) {
    return 'Koneksi berhasil: $reply';
  }

  @override
  String connectionFailed(String error) {
    return 'Koneksi gagal: $error';
  }

  @override
  String usageTokensToday(String tokens) {
    return '$tokens token hari ini';
  }

  @override
  String usageToday(String tokens, String cost) {
    return '$tokens token hari ini, sekitar $cost';
  }

  @override
  String get dailyCapReached =>
      'Batas harian tercapai. Permintaan AI bisa dilanjutkan besok.';

  @override
  String get taskRouting => 'Penyedia per tugas';

  @override
  String get taskRoutingHelp =>
      'Pilih penyedia untuk tiap tugas. Biarkan model kosong untuk memakai bawaan penyedia; model verifikasi yang lebih murah disarankan.';

  @override
  String get routeAutomatic => 'Otomatis';

  @override
  String get routeProvider => 'Penyedia';

  @override
  String get routeModel => 'Model (opsional)';

  @override
  String get taskDecoys => 'Pengecoh';

  @override
  String get taskVerify => 'Verifikasi';

  @override
  String get taskEnrich => 'Saran';

  @override
  String get settings => 'Pengaturan';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Terang';

  @override
  String get themeDark => 'Gelap';

  @override
  String get questionFont => 'Huruf soal';

  @override
  String get questionFontMincho => 'Mincho';

  @override
  String get questionFontGothic => 'Gothic';

  @override
  String get questionFontTextbook => 'Buku teks';

  @override
  String get autoAdvance => 'Lanjut otomatis saat benar';

  @override
  String get autoAdvanceHelp =>
      'Kartu berikutnya muncul sesaat kemudian. Jawaban salah tetap menunggu tombol Berikutnya.';

  @override
  String get exportBackup => 'Ekspor cadangan';

  @override
  String get importBackup => 'Impor cadangan';

  @override
  String get backupExported => 'Cadangan tersimpan.';

  @override
  String get backupExportError => 'Cadangan gagal diekspor.';

  @override
  String get backupImported => 'Cadangan dipulihkan.';

  @override
  String get backupImportError => 'Gagal mengimpor cadangan.';

  @override
  String get backupInvalidFile => 'Berkas ini bukan cadangan Narai yang valid.';

  @override
  String backupVersionMismatch(int found, int supported) {
    return 'Versi skema cadangan $found tidak didukung. Aplikasi ini memakai versi $supported.';
  }

  @override
  String get backupImportConfirmTitle => 'Pulihkan cadangan?';

  @override
  String get backupImportConfirmBody =>
      'Ini menggantikan semua dek, kata, kartu, ulasan, dan pengaturan saat ini. Kunci API tidak ada di cadangan dan harus dimasukkan lagi.';

  @override
  String decreaseNumber(String label) {
    return 'Kurangi: $label';
  }

  @override
  String increaseNumber(String label) {
    return 'Tambah: $label';
  }

  @override
  String get closeReview => 'Tutup ulasan';

  @override
  String get comesBack => 'Muncul lagi di akhir ronde';

  @override
  String get cardPaused => 'Kartu ini dijeda sampai katanya diedit';

  @override
  String roundPosition(int position, int total, int correct) {
    return 'Kartu ke-$position dari $total di ronde ini, $correct benar';
  }

  @override
  String get allCardsDone => 'Semua kartu selesai';

  @override
  String missedWords(int count) {
    return '$count kata yang tadi salah';
  }

  @override
  String get yourChoice => 'Pilihanmu';

  @override
  String get sessionResults => 'Hasil sesi';

  @override
  String averageTime(String seconds) {
    return 'Rata-rata $seconds detik';
  }

  @override
  String reviewCards(int count) {
    return 'Ulas $count kartu';
  }

  @override
  String dueToday(int count) {
    return '$count kartu untuk diulas hari ini';
  }

  @override
  String get nothingToday => 'Tidak ada kartu hari ini';

  @override
  String deckSummary(int count, String language) {
    String _temp0 = intl.Intl.selectLogic(language, {
      'id': 'bahasa Indonesia',
      'other': 'bahasa Inggris',
    });
    return '$count kata, arti dalam $_temp0';
  }

  @override
  String get coverAnswers => 'Geser, tutup semua jawaban';

  @override
  String showAnswer(String word) {
    return 'Lihat jawaban $word';
  }

  @override
  String hideAnswer(String word) {
    return 'Tutup jawaban $word';
  }

  @override
  String get closeSearch => 'Tutup pencarian';

  @override
  String get wordHint => 'Tulis katanya';

  @override
  String get readingHint => 'Tulis bacaannya';

  @override
  String get readingAutomatic => 'Terisi otomatis';

  @override
  String moreMatches(int count) {
    return 'Tampilkan $count lagi';
  }

  @override
  String get glossHint => 'Tulis artinya';

  @override
  String glossLanguageHelp(String language) {
    String _temp0 = intl.Intl.selectLogic(language, {
      'id': 'bahasa Indonesia',
      'other': 'bahasa Inggris',
    });
    return 'Dalam $_temp0';
  }

  @override
  String dictionaryHint(String definition) {
    return 'Kamus: $definition';
  }

  @override
  String get aiSuggestion => 'Saran AI';

  @override
  String get exampleLabel => 'contoh';

  @override
  String get partOfSpeechUnset => 'belum diisi';

  @override
  String get decoysAutomatic => 'Dibuat otomatis';

  @override
  String get decoyPoolsHelp =>
      'Pilihan salah yang muncul saat ulasan. Ketuk untuk mengubahnya.';

  @override
  String decoyOf(String face, int number) {
    return 'Pengecoh $face $number';
  }

  @override
  String regeneratePoolOf(String face) {
    return 'Buat ulang pengecoh $face';
  }

  @override
  String deleteTitle(String name) {
    return 'Hapus $name?';
  }

  @override
  String get deleteEntryBody =>
      'Kartu, pengecoh, dan riwayat ulasannya ikut dihapus permanen.';

  @override
  String deleteDeckBody(int count) {
    return '$count kata di dalamnya dan riwayat ulasannya ikut dihapus permanen. Untuk menyimpan salinan, ekspor cadangan di Pengaturan dulu.';
  }

  @override
  String get decoysNotMade =>
      'Pengecoh tidak cukup. Kamu bisa menulisnya sendiri.';

  @override
  String get deckDirections => 'Arah soal';

  @override
  String get directionCorner => 'soal, lalu jawaban';

  @override
  String directionLabel(String prompt, String answer) {
    return '$prompt ke $answer';
  }

  @override
  String get directionsHelp =>
      'Soal dari arti baru muncul setelah kamu mulai hafal katanya.';

  @override
  String deckLanguageFixed(String language) {
    String _temp0 = intl.Intl.selectLogic(language, {
      'id': 'bahasa Indonesia',
      'other': 'bahasa Inggris',
    });
    return 'Arti dalam $_temp0. Untuk bahasa lain, buat dek baru.';
  }

  @override
  String get decoysStillMissing =>
      'Pengecoh dibuat ulang. Sebagian kata masih kekurangan pengecoh.';

  @override
  String get reviewAllDecks => 'Ulasan di semua dek';

  @override
  String get reminderRefused =>
      'Pengingat dimatikan lagi. Izinkan notifikasi Narai di pengaturan ponsel dulu.';

  @override
  String get switchOn => 'Nyala';

  @override
  String get switchOff => 'Mati';

  @override
  String get appLanguage => 'Bahasa aplikasi';

  @override
  String get questionFontPending =>
      'Mincho diunduh bersama kamus. Sampai selesai, font sistem yang dipakai.';

  @override
  String get providersHelp =>
      'Dicoba berurutan. Kalau yang pertama gagal, Narai memakai yang berikutnya.';

  @override
  String get providersPrivacy =>
      'Yang dikirim hanya kata, bacaan, arti, kelas kata, dan beberapa jawaban dari dek yang sama. Kunci API disimpan di ponselmu.';

  @override
  String providerOrder(int number) {
    return 'Urutan $number';
  }

  @override
  String get providerInactive => 'Nonaktif, jadi tidak dipakai';

  @override
  String get providerNotAllowed => 'Belum diizinkan, jadi belum dipakai';

  @override
  String get edit => 'Ubah';

  @override
  String get deleteProviderBody =>
      'Kunci API dan catatan penggunaannya ikut dihapus.';

  @override
  String usageTodayUnder(String tokens, String cost) {
    return '$tokens token hari ini, di bawah $cost';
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
  String get dictionaryPackChoose => 'Pilih kamus';

  @override
  String get welcomeMeaning => 'kebiasaan';

  @override
  String get welcomeLanguage =>
      'Pilih bahasa aplikasi. Bisa diganti nanti di Pengaturan.';

  @override
  String get welcomeNext => 'Lanjut';

  @override
  String get firstDeckTitle => 'Buat dek pertamamu';

  @override
  String get firstDeckHelp =>
      'Kamu bisa mulai menambah kata sambil menunggu kamus.';

  @override
  String get deckNameHint => 'Misalnya JLPT N5';

  @override
  String get openAnswers => 'Geser, buka semua jawaban';

  @override
  String get slideSheet => 'Geser';

  @override
  String get slideSheetHint => 'atau per kata';

  @override
  String editEntryOf(String word) {
    return 'Ubah $word';
  }

  @override
  String get reportProblem => 'Laporkan masalah';

  @override
  String get reportDescription => 'Apa yang terjadi?';

  @override
  String get reportDetails => 'Detail teknis';

  @override
  String get reportDetailsHelp =>
      'Detail ini membantu kami mencari penyebabnya. Isinya bisa memuat kata dari dekmu. Hapus apa pun yang tidak ingin kamu kirim.';

  @override
  String reportHelp(String address) {
    return '\"Kirim\" membuka aplikasi emailmu. Kamu juga bisa menyalin laporan ini dan mengirimnya ke $address.';
  }

  @override
  String get reportCopy => 'Salin laporan';

  @override
  String get reportSend => 'Kirim';

  @override
  String get reportCopied => 'Laporan disalin.';

  @override
  String get reportNoEmailApp =>
      'Aplikasi email tidak bisa dibuka. Salin saja laporannya.';
}
