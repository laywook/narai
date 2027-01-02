# Narai

Japanese vocabulary flashcards that you answer by choosing, not by grading
yourself. Made for Indonesian speakers, with English supported too.

<p>
  <img src="docs/screenshots/words.png" width="30%" alt="A deck of six JLPT N5 words, with one red sheet over the readings and meanings; it is cut away at one word to show them">
  <img src="docs/screenshots/question.png" width="30%" alt="A review question: choose the reading of 友達 from four similar readings">
  <img src="docs/screenshots/answer.png" width="30%" alt="The correct answer circled in red pen, with the meaning, an example sentence and a Next button">
</p>

**[Download the latest APK](https://github.com/laywook/narai/releases/latest)**
(Android 11 or later). On first launch, choose a language and a dictionary to
download, about 25 MB.

On the release page, try the file ending in `-arm64.apk` first: it is a smaller
download for most phones. If it does not install or does not open, download the
`.apk` file without `-arm64` instead. Do not uninstall Narai first, because that
deletes your decks. If a release has only one APK, take that one.

**Bahasa Indonesia:** Narai adalah aplikasi kartu kosakata bahasa Jepang untuk
penutur bahasa Indonesia. Tambahkan kata, lalu jawab soal pilihan ganda;
aplikasi menilai jawaban dan menjadwalkan ulasan berikutnya. Ulasan bisa
dilakukan offline, tanpa akun dan tanpa iklan. Unduh APK dari tautan di atas:
coba dulu berkas yang berakhiran `-arm64.apk`, yang unduhannya lebih kecil dan
cocok untuk kebanyakan ponsel. Kalau tidak bisa dipasang atau tidak bisa dibuka,
unduh berkas `.apk` yang tanpa `-arm64`. Jangan hapus Narai dulu, karena dek
Anda ikut terhapus. Kalau rilisnya hanya punya satu APK, ambil berkas itu.

## Features

- **Your own words:** type a Japanese word and the dictionary suggests its
  reading. You write the meaning, in Indonesian or English.
- **Tricky wrong answers:** look-alike kanji, similar readings and meanings from
  your other words.
- **No self-grading:** your answer and how quickly you give it set the next
  review, scheduled with [FSRS](https://github.com/open-spaced-repetition).
- **Offline reviews:** there is no account, no ads and no analytics.
- **Optional AI:** add your own API key to get suggested meanings and better
  wrong answers. Nothing is sent to a provider until you agree.
- **Backups:** export your data to a file and import it again.

## How it works

Each word becomes up to six cards, covering kanji, reading and meaning in both
directions, or two cards when it has no separate reading. A card appears in
reviews once it has three wrong answers, which the code calls Decoys. Local
rules make them when a word is saved, and an LLM can improve them in the
background.

[GLOSSARY.md](GLOSSARY.md) defines the terms used in the code, and
[docs/adr](docs/adr) records the design decisions. The app was planned with an
on-device model, which is deferred: see the
[plan](docs/plans/on-device-decoy-pipeline.md) and the
[model comparison](docs/experiments/2026-12-08-on-device-model-bake-off.md).

## Run

```sh
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
flutter run
```

Debug and profile builds install as **Narai Dev**, with their own app ID and
data. Release builds install as **Narai** and use the production app ID, so
`flutter run --release` replaces the production app; use `flutter run` or
`flutter run --profile` for development.

## Sign Android releases

Android release builds need a private signing key and fail without one. Create
it once, outside the repo:

```sh
keytool -genkeypair -v -keystore ~/narai-release.jks -storetype PKCS12 \
  -alias narai -keyalg RSA -keysize 4096 -validity 10000
```

Then create `android/key.properties`, which git ignores:

```properties
storeFile=/absolute/path/to/narai-release.jks
storePassword=...
keyAlias=narai
keyPassword=...
```

PKCS12 keystores use the same password for both. Back up the keystore and its
password: without them no published install can be updated.

Version 0.1.0 was signed with a debug key, so its users must export a backup,
uninstall, install the new version and import the backup.

## Build the release APKs

Each release has two APKs: a small one with arm64 code only, and the full one,
which old 32-bit phones need. Build both from the same commit, without changing
the version in `pubspec.yaml` in between, and on the same machine with the same
`android/key.properties`, so they share a version code and a signing key. Both
builds write `build/app/outputs/flutter-apk/app-release.apk`, so rename the
first file before building the second:

```sh
flutter build apk --target-platform android-arm64
mv build/app/outputs/flutter-apk/app-release.apk narai-<version>-arm64.apk
flutter build apk
mv build/app/outputs/flutter-apk/app-release.apk narai-<version>.apk
```

Do not use `--split-per-abi`: it raises the version code by 1,000 or more, so a
user of such an APK could not go back to a normal one later.

Check the small APK before publishing it. This must print some lines, all
starting with `lib/arm64-v8a/`:

```sh
unzip -Z1 narai-<version>-arm64.apk 'lib/*'
```

`--target-platform` limits only Flutter's own code, so `android/app/build.gradle.kts`
leaves out what Android libraries such as Sentry's add for other processors. If
any other line shows, do not publish the small file: a 32-bit phone could install
it and then fail to open it.

Attach both APKs to the release, along with the
[dictionary manifests](#build-the-dictionary-pack), and list both under `Files`
in the release notes:

- `narai-<version>-arm64.apk`: for most phones (Android 11 or later).
- `narai-<version>.apk`: for all phones, including old 32-bit ones.

## Test the dictionary download on a device

Serve a locally built pack and point the app at its manifest:

```sh
dart run tool/build_dictionary.dart \
  --jmdict jmdict-eng.json --jlpt JLPT_vocab_ALL.json \
  --out /tmp/dictionary/pack-v1.sqlite \
  --manifest /tmp/dictionary/dictionary-manifest.json \
  --version local-v1 --url http://127.0.0.1:8000/pack-v1.sqlite \
  --font ZenOldMincho-Regular.ttf \
  --font-url http://127.0.0.1:8000/ZenOldMincho-Regular.ttf
(cd /tmp/dictionary && python3 -m http.server 8000)
adb reverse tcp:8000 tcp:8000
flutter run --profile \
  --dart-define=DICTIONARY_MANIFEST_URL=http://127.0.0.1:8000/dictionary-manifest.json
```

For the full pack, build with `--full` and also pass
`--dart-define=DICTIONARY_FULL_MANIFEST_URL=...`.

Debug and profile manifests allow cleartext for this local server; release
builds require HTTPS.

## Test

```sh
flutter test
```

## Privacy

AI features are opt-in per provider: adding a key shows a data-sharing notice,
and the choice is revocable from the provider menu. The About screen carries
the JMdict, JLPT and font credits.

Release builds send crash reports to Narai's Sentry project; debug and profile
builds never do. For your own release build, turn them off or use your own
project:

```sh
flutter build apk --dart-define=SENTRY_DSN=
flutter build apk --dart-define=SENTRY_DSN=https://...
```

"Report a problem" in Settings and on error screens fills in an email to
`support@laywook.com`. The user reviews it and sends it from their own email app.

The policy and store-form answers live in
[docs/store](docs/store): [privacy policy](docs/store/privacy-policy.md),
[Play data safety](docs/store/play-data-safety.md) and
[App Store privacy labels](docs/store/app-store-privacy.md).

## Build the dictionary pack

The downloadable packs are generated, not hand-edited. The N5–N1 pack:

```sh
dart run tool/build_dictionary.dart \
  --jmdict jmdict-eng.json \
  --jlpt JLPT_vocab_ALL.json \
  --out jmdict-n5-n1.sqlite \
  --manifest dictionary-manifest.json \
  --version 2026-12-09 \
  --url https://github.com/laywook/narai/releases/download/dictionary-2026-12-09/jmdict-n5-n1.sqlite \
  --font ZenOldMincho-Regular.ttf \
  --font-url https://github.com/laywook/narai/releases/download/dictionary-2026-12-09/ZenOldMincho-Regular.ttf
```

The full JMdict pack needs `--full` and a version ending in `-full`. It is
published gzipped, so upload the `.sqlite.gz` file:

```sh
dart run tool/build_dictionary.dart --full \
  --jmdict jmdict-eng.json \
  --jlpt JLPT_vocab_ALL.json \
  --out jmdict-full.sqlite \
  --manifest dictionary-full-manifest.json \
  --version 2026-12-24-full \
  --url https://github.com/laywook/narai/releases/download/<tag>/jmdict-full.sqlite.gz \
  --font ZenOldMincho-Regular.ttf \
  --font-url https://github.com/laywook/narai/releases/download/<tag>/ZenOldMincho-Regular.ttf
```

The app reads both manifests from the **latest** release, so every release must
carry `dictionary-manifest.json` and `dictionary-full-manifest.json`; without
one, that choice fails to download. The pack sizes and word counts shown in the
app are text in `lib/core/l10n`; update them when a pack changes noticeably.

`--levels` narrows the pack for a fixture or a smaller build; without it the
script keeps N5–N1. The manifest holds the version, download URL, byte size and
SHA-256 the app checks before installing. An optional `font` entry carries the
same fields for the Zen Old Mincho question font; without it, or until its
download finishes, review falls back to the system font. Publish the manifest and pack as
GitHub Release assets; the app reads
`releases/latest/download/dictionary-manifest.json` by default, and
`--dart-define=DICTIONARY_MANIFEST_URL=...` points a build at a CDN or staging
manifest instead. Inputs are the JMdict and JLPT sources credited below.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).
Report security problems privately, as described in
[SECURITY.md](SECURITY.md).

## Licences

The app code is under the [MIT License](LICENSE). That licence does not cover
the data and fonts: the Dictionary Packs are CC BY-SA 4.0, and the downloaded
[Zen Old Mincho](https://github.com/googlefonts/zen-oldmincho) and the
[bundled fonts](assets/fonts/README.md) are under the
[SIL Open Font License 1.1](https://openfontlicense.org).

### Dictionary data

The downloaded Dictionary Pack is a modified, reduced subset of:

- **JMdict**, © Electronic Dictionary Research and Development Group (EDRDG),
  via [jmdict-simplified](https://github.com/scriptin/jmdict-simplified),
  licensed under
  [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
  Changes: reduced to the N5–N1 word list (N5–N1 pack only), readings and parts of speech
  normalised into the app's pack schema, short English definitions kept as
  insert hints, and JLPT levels joined in, plus a full-JMdict normal-form index
  used to reject same-Reading kanji Decoys (search-only forms excluded).
- **JLPT vocabulary lists** by Jonathan Waller (tanos.co.uk), licensed under
  Creative Commons BY, distributed as JSON by
  [Bluskyo/JLPT_Vocabulary](https://github.com/Bluskyo/JLPT_Vocabulary) (MIT).

The generated pack is distributed under the same CC BY-SA 4.0 terms as JMdict.
The in-app About screen names and links the sources, and lists the licences of
the packages the app uses.
