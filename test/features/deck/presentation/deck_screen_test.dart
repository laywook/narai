import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/dictionary/domain/dictionary.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/deck/domain/deck.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/decoy/data/decoy_repository.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/review/data/review_repository.dart';
import 'package:narai/features/review/data/study_repository.dart';
import 'package:narai/features/settings/data/settings_repository.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/features/deck/presentation/deck_screen.dart';
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/theme/question_font.dart';
import 'package:narai/core/theme/theme.dart';
import 'package:narai/features/settings/domain/settings.dart';

import '../../../support/seed.dart';

class _LoadedFontController extends QuestionFontController {
  @override
  String? familyFor(QuestionFont setting) =>
      setting == QuestionFont.mincho ? minchoFontFamily : null;
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  Future<void> showDeck(
    WidgetTester tester,
    Deck deck, {
    QuestionFontController? fontController,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          if (fontController != null)
            questionFontControllerProvider.overrideWithValue(fontController),
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
          readingSourceProvider.overrideWithValue(const _EmptyReadingSource()),
          decoyRepositoryProvider.overrideWithValue(DriftDecoyRepository(db)),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          home: DeckScreen(deck: deck),
          routes: naraiRoutes(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<Deck> pumpDeck(
    WidgetTester tester, {
    String name = 'Test deck',
  }) async {
    final deck = await seedDeck(db, name: name);
    await showDeck(tester, deck);
    return deck;
  }

  testWidgets('the deck lists each Entry and its Cards', (tester) async {
    final entries = DriftEntryRepository(db);
    final deck = await seedDeck(db);
    final now = DateTime.now();
    const word = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    const bare = Entry(
      id: 0,
      kanji: 'きつね',
      reading: '',
      gloss: 'rubah',
      glossLanguage: GlossLanguage.id,
    );
    await entries.add(deck.id, word, materialiseCards(word), now);
    await entries.add(deck.id, bare, materialiseCards(bare), now);
    await showDeck(tester, deck);

    expect(find.text('猫'), findsOneWidget);
    expect(find.text('きつね'), findsOneWidget);
    expect(await db.select(db.cards).get(), hasLength(8));
    expect(find.textContaining('→'), findsNothing);

    // A tap on the word opens it.
    await tester.tap(find.text('きつね'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('entry.gloss')))
          .controller
          ?.text,
      'rubah',
    );
  });

  Future<Deck> seedWords(List<(String, String, String)> words) async {
    final deck = await seedDeck(db);
    for (final (kanji, reading, gloss) in words) {
      final word = Entry(
        id: 0,
        kanji: kanji,
        reading: reading,
        gloss: gloss,
        glossLanguage: GlossLanguage.id,
      );
      await DriftEntryRepository(db)
          .add(deck.id, word, materialiseCards(word), DateTime.now());
    }
    return deck;
  }

  const catAndDog = [('猫', 'ねこ', 'kucing'), ('犬', 'いぬ', 'anjing')];
  Finder answer(int entryId) => find.byKey(Key('entry.answer.$entryId'));
  final tab = find.byKey(const Key('deck.slide'));

  /// Taps the tab's arrows, which stay on the screen.
  Future<void> tapTab(WidgetTester tester, {bool settle = true}) async {
    await tester.tapAt(tester.getRect(tab).centerLeft + const Offset(22, 0));
    if (settle) await tester.pumpAndSettle();
  }

  /// Whether the red sheet is painted over all of [text], corner to corner.
  Future<bool> covered(WidgetTester tester, String text) async {
    final area = tester.getRect(find.text(text));
    final red = NaraiColors.light.sheet;
    return (await tester.runAsync(() async {
      final image = await captureImage(
        tester.element(find.byType(MaterialApp)),
      );
      final bytes = (await image.toByteData())!;
      final width = image.width;
      image.dispose();
      final ratio = width / tester.getSize(find.byType(MaterialApp)).width;
      return [
        area.topLeft,
        area.topRight,
        area.center,
        area.bottomLeft,
        area.bottomRight,
      ].every((point) {
        final at =
            ((point.dy * ratio).floor() * width + (point.dx * ratio).floor()) *
            4;
        return (bytes.getUint8(at) - red.r * 255).abs() < 3 &&
            (bytes.getUint8(at + 1) - red.g * 255).abs() < 3;
      });
    }))!;
  }

  void usePhone(WidgetTester tester, {Size size = const Size(390, 844)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('one sheet covers every answer until a word is slid open', (
    tester,
  ) async {
    usePhone(tester);
    final semantics = tester.ensureSemantics();
    await showDeck(tester, await seedWords(catAndDog));

    expect(await covered(tester, 'kucing'), isTrue);
    expect(await covered(tester, 'いぬ'), isTrue);
    expect(await covered(tester, '猫'), isFalse);
    // Covered answers are not read out either.
    expect(find.bySemanticsLabel(RegExp('kucing')), findsNothing);
    expect(find.bySemanticsLabel('Lihat jawaban 猫'), findsOneWidget);

    await tester.fling(answer(1), const Offset(60, 0), 800);
    await tester.pumpAndSettle();
    expect(await covered(tester, 'kucing'), isFalse);
    expect(await covered(tester, 'anjing'), isTrue);
    expect(
      find.bySemanticsLabel('ねこ. kucing. Tutup jawaban 猫'),
      findsOneWidget,
    );

    // A tap does the whole slide too, and none of this opens Edit.
    await tester.tap(answer(1));
    await tester.pumpAndSettle();
    expect(await covered(tester, 'kucing'), isTrue);
    await tester.tap(find.bySemanticsLabel('Lihat jawaban 犬'));
    await tester.pumpAndSettle();
    expect(await covered(tester, 'anjing'), isFalse);
    expect(find.byKey(const Key('entry.gloss')), findsNothing);
    semantics.dispose();
  });

  testWidgets('Geser opens every answer, and then covers them again', (
    tester,
  ) async {
    usePhone(tester);
    final semantics = tester.ensureSemantics();
    final deck = await seedWords(catAndDog);
    await showDeck(tester, deck);
    expect(find.text('atau per kata'), findsOneWidget);

    expect(find.bySemanticsLabel('Geser, buka semua jawaban'), findsOneWidget);
    await tapTab(tester);
    expect(await covered(tester, 'kucing'), isFalse);
    expect(await covered(tester, 'anjing'), isFalse);
    // The tab's arrows stay in reach.
    expect(tester.getRect(tab).left, 390 - 44);

    expect(find.bySemanticsLabel('Geser, tutup semua jawaban'), findsOneWidget);
    await tapTab(tester);
    expect(await covered(tester, 'kucing'), isTrue);

    // With one word open, the first tap covers it.
    await tester.tap(answer(1));
    await tester.pumpAndSettle();
    await tapTab(tester);
    expect(await covered(tester, 'kucing'), isTrue);

    // Every visit starts covered.
    await tapTab(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    await showDeck(tester, deck);
    expect(await covered(tester, 'kucing'), isTrue);
    semantics.dispose();
  });

  testWidgets('the sheet stays where a slow slide leaves it', (tester) async {
    usePhone(tester);
    await showDeck(tester, await seedWords(catAndDog));
    final start = tester.getRect(tab).left;
    Future<void> slide(double by) async {
      await tester.timedDrag(
        tab,
        Offset(by, 0),
        const Duration(seconds: 1),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
    }

    // A word opened by hand stays open until the edge passes it.
    await tester.tap(answer(1));
    await tester.pumpAndSettle();
    await slide(90);
    final halfway = tester.getRect(tab).left;
    expect(halfway, inInclusiveRange(start + 60, start + 91));
    expect(await covered(tester, 'kucing'), isFalse);

    // Nudged, it falls back; with little left to go, it finishes.
    await slide(30);
    expect(tester.getRect(tab).left, closeTo(halfway + 20, 21));
    await slide(-120);
    expect(tester.getRect(tab).left, start);
    expect(await covered(tester, 'kucing'), isTrue);
  });

  testWidgets('the sheet covers rows as they scroll', (tester) async {
    usePhone(tester);
    await showDeck(
      tester,
      await seedWords([
        for (var i = 10; i < 40; i++) ('猫$i', 'ねこ$i', 'kucing$i'),
      ]),
    );
    await tester.tap(answer(3));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -100));
    await tester.pumpAndSettle();

    expect(await covered(tester, 'kucing12'), isFalse);
    expect(await covered(tester, 'kucing13'), isTrue);
    expect(await covered(tester, 'ねこ16'), isTrue);
    // The title makes room, and the tab stays.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Test deck').hitTestable(), findsNothing);
    expect(tab.hitTestable(), findsOneWidget);
  });

  testWidgets('a saved Entry is open on return', (tester) async {
    usePhone(tester);
    await showDeck(tester, await seedWords(catAndDog));

    await tester.tap(find.text('猫'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('entry.gloss')), 'si kucing');
    await tester.pump();
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();
    expect(await covered(tester, 'si kucing'), isFalse);
    expect(await covered(tester, 'anjing'), isTrue);

    // Going back without saving leaves the sheet alone.
    await tester.tap(find.text('犬'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(await covered(tester, 'anjing'), isTrue);
  });

  testWidgets('long words and meanings stay whole under the sheet', (
    tester,
  ) async {
    usePhone(tester, size: const Size(360, 640));
    const gloss = 'cahaya matahari yang menembus sela-sela dedaunan';
    await showDeck(
      tester,
      await seedWords([
        ('コミュニケーション', 'こもれび', gloss),
        ('一生懸命', 'いっしょうけんめい', 'pengalaman'),
      ]),
    );

    // Two lines from six characters, and none starts with ー.
    expect(find.text('コミュニ\nケーション'), findsOneWidget);
    final word = tester.widget<Text>(find.text('一生懸命'));
    expect(word.style!.fontSize, 31);
    // No word splits: the text shrinks until its longest word fits.
    expect(tester.getSize(find.text('pengalaman')).height, lessThan(24));
    final meaning = find.textContaining('cahaya');
    expect(tester.getSize(meaning).height, greaterThan(50));
    expect(await covered(tester, tester.widget<Text>(meaning).data!), isTrue);
    expect(await covered(tester, 'いっしょうけんめい'), isTrue);
  });

  testWidgets('the open sheet can be pulled back beside a back swipe', (
    tester,
  ) async {
    usePhone(tester);
    await showDeck(tester, await seedWords(catAndDog));
    await tapTab(tester);
    expect(tester.getRect(tab).left, 390 - 44);

    // Android keeps the screen's edge for itself.
    tester.view.systemGestureInsets = const FakeViewPadding(right: 30);
    await tester.pumpAndSettle();
    expect(tester.getRect(tab).left, 390 - 30 - 30);
    expect(await covered(tester, 'kucing'), isFalse);
  });

  testWidgets('a slide taken up midway goes on from there', (tester) async {
    usePhone(tester);
    await showDeck(tester, await seedWords(catAndDog));
    final start = tester.getRect(tab).left;
    final hold = tester.getCenter(tab);
    await tapTab(tester, settle: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final midway = tester.getRect(tab).left;
    expect(midway, greaterThan(start));

    final finger = await tester.startGesture(hold.translate(midway - start, 0));
    for (var i = 0; i < 4; i++) {
      await finger.moveBy(const Offset(-10, 0));
    }
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.getRect(tab).left, lessThanOrEqualTo(midway));
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('an answer half in sight is still one to show', (tester) async {
    usePhone(tester);
    final semantics = tester.ensureSemantics();
    await showDeck(tester, await seedWords(catAndDog));
    await tester.timedDrag(
      answer(1),
      const Offset(120, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    final show = find.semantics.byLabel('Lihat jawaban 猫');
    expect(show, findsOne);
    tester.semantics.tap(show);
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel(RegExp('^ねこ. kucing')), findsOne);
    expect(await covered(tester, 'kucing'), isFalse);
    semantics.dispose();
  });

  testWidgets('the sheet does not glide when motion is reduced', (
    tester,
  ) async {
    usePhone(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await showDeck(tester, await seedWords(catAndDog));
    await tapTab(tester, settle: false);
    await tester.pump();
    final open = tester.getRect(tab).left;
    await tester.pumpAndSettle();
    expect(tester.getRect(tab).left, open);
    expect(await covered(tester, 'kucing'), isFalse);
  });

  testWidgets('a long Gloss is cut only beside the sheet', (tester) async {
    usePhone(tester, size: const Size(390, 1600));
    final gloss = List.filled(12, 'naik; masuk').join('; ');
    await showDeck(
      tester,
      await seedWords([('上がる', 'あがる', gloss), ('犬', 'いぬ', 'anjing')]),
    );
    int? lines() => tester.widget<Text>(find.text(gloss)).maxLines;
    expect(lines(), 4);

    // A match shows why it matches.
    await tester.tap(find.byTooltip('Cari kata'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('deck.search')), 'masuk');
    await tester.pumpAndSettle();
    expect(lines(), isNull);
    await tester.tap(find.byTooltip('Tutup pencarian'));
    await tester.pumpAndSettle();

    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(lines(), isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text gets a strip for each word', (tester) async {
    usePhone(tester, size: const Size(360, 1200));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await showDeck(tester, await seedWords(catAndDog));

    expect(await covered(tester, 'kucing'), isTrue);
    expect(await covered(tester, '猫'), isFalse);
    await tester.tap(answer(1));
    await tester.pumpAndSettle();
    expect(await covered(tester, 'kucing'), isFalse);
    await tapTab(tester);
    expect(await covered(tester, 'kucing'), isTrue);
    await tapTab(tester);
    expect(await covered(tester, 'kucing'), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('searching narrows the deck to matching Entries', (tester) async {
    usePhone(tester);
    final semantics = tester.ensureSemantics();
    await showDeck(tester, await seedWords(catAndDog));
    final search = find.byKey(const Key('deck.search'));

    await tester.tap(find.byTooltip('Cari kata'));
    await tester.pumpAndSettle();
    expect(await covered(tester, 'kucing'), isTrue);
    await tester.enterText(search, 'anjing');
    await tester.pumpAndSettle();
    // A match is uncovered, so it shows why it matches.
    expect(find.text('犬'), findsOneWidget);
    expect(find.text('猫'), findsNothing);
    expect(tab, findsNothing);
    expect(await covered(tester, 'いぬ'), isFalse);
    expect(find.semantics.byLabel('犬\nいぬ\nanjing'), findsOne);

    // The filtered row opens its own Entry, and the search survives the trip.
    await tester.tap(find.text('いぬ'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('entry.gloss')))
          .controller
          ?.text,
      'anjing',
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('犬'), findsOneWidget);
    expect(find.text('猫'), findsNothing);

    await tester.enterText(search, 'burung');
    await tester.pump();
    expect(
      find.text('Tidak ada kata yang cocok dengan pencarianmu.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Tutup pencarian'));
    await tester.pumpAndSettle();
    expect(search, findsNothing);
    expect(await covered(tester, 'kucing'), isTrue);

    // Back closes a search before it leaves the Deck.
    await tester.tap(find.byTooltip('Cari kata'));
    await tester.pumpAndSettle();
    await tester.enterText(search, 'anjing');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(search, findsNothing);
    expect(find.text('犬'), findsOneWidget);
    expect(find.text('猫'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('entry kanji and reading use the loaded question font', (
    tester,
  ) async {
    final entries = DriftEntryRepository(db);
    final deck = await seedDeck(db);
    const word = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    await entries.add(deck.id, word, materialiseCards(word), DateTime.now());
    final fontController = _LoadedFontController();
    addTearDown(fontController.dispose);

    await showDeck(tester, deck, fontController: fontController);

    expect(
      tester.widget<Text>(find.text('猫')).style?.fontFamily,
      minchoFontFamily,
    );
    expect(
      tester.widget<Text>(find.text('ねこ')).style?.fontFamily,
      minchoFontFamily,
    );
    final gloss = tester.widget<Text>(find.text('kucing'));
    final systemFamily = Theme.of(tester.element(find.text('kucing')))
        .textTheme
        .bodyLarge
        ?.fontFamily;
    expect(gloss.style?.fontFamily, systemFamily);
  });

  testWidgets('an empty deck invites the user to add a word', (tester) async {
    await pumpDeck(tester);

    expect(
      find.text('Belum ada kata. Tambahkan satu untuk mulai.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('deck.openSearch')), findsNothing);
    expect(find.byKey(const Key('deck.slide')), findsNothing);
  });

  testWidgets('the review action shows due Cards', (tester) async {
    final deck = await seedReviewableEntry(db);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          home: DeckScreen(deck: deck),
          routes: naraiRoutes(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('猫'), findsOneWidget);
    expect(find.text('Pilih arti yang benar'), findsOneWidget);
  });

  testWidgets('Review shows its due count and steps back at zero', (
    tester,
  ) async {
    final deck = await seedReviewableEntry(db);
    await showDeck(tester, deck);
    final review = find.byKey(const Key('deck.startReview'));
    final add = find.byKey(const Key('deck.addEntry'));
    final fill = Theme.of(tester.element(review)).colorScheme.primary;
    Finder filled(Finder button) => find.ancestor(
      of: button,
      matching: find.byWidgetPredicate(
        (widget) => widget is Material && widget.color == fill,
      ),
    );

    expect(find.text('Ulas 1 kartu'), findsOneWidget);
    expect(filled(review), findsOneWidget);
    expect(filled(add), findsNothing);

    // Answering the only due Card updates the button on return.
    await tester.tap(review);
    await tester.pumpAndSettle();
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Ulasan'), findsOneWidget);
    expect(filled(review), findsNothing);
    expect(filled(add), findsOneWidget);

    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada kartu untuk diulas.'), findsOneWidget);
  });

  testWidgets('a failed Entry says so and can be tried again', (tester) async {
    final deck = await seedReviewableEntry(db);
    await db
        .update(db.decoyPools)
        .write(
          const DecoyPoolsCompanion(
            items: Value('[]'),
            status: Value('failed'),
          ),
        );
    for (final (kanji, reading, gloss) in [
      ('犬', 'いぬ', 'anjing'),
      ('鳥', 'とり', 'burung'),
      ('魚', 'さかな', 'ikan'),
    ]) {
      final word = Entry(
        id: 0,
        kanji: kanji,
        reading: reading,
        gloss: gloss,
        glossLanguage: GlossLanguage.id,
      );
      await DriftEntryRepository(db)
          .add(deck.id, word, materialiseCards(word), DateTime.now());
    }
    usePhone(tester);
    await showDeck(tester, deck);
    expect(find.text('Sebagian pengecoh gagal dibuat.'), findsOneWidget);
    // The sheet covers the answer, not the message below it.
    expect(await covered(tester, 'kucing'), isTrue);
    expect(await covered(tester, 'Coba lagi'), isFalse);

    await tester.tap(find.byKey(const Key('entry.retry.1')));
    await tester.pumpAndSettle();

    expect(find.text('Sebagian pengecoh gagal dibuat.'), findsNothing);
    final pool = await DriftDecoyRepository(db).poolFor(1, Face.gloss);
    expect(pool!.decoys, unorderedEquals(['anjing', 'burung', 'ikan']));
  });

  testWidgets('directions saved in settings apply to the next Entry', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    final deck = await seedDeck(db);
    await showDeck(tester, deck);

    await tester.tap(find.byKey(const Key('deck.openSettings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('direction.kanji.reading')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('settings.save')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('deck.addEntry')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('entry.kanji')), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const Key('entry.reading')), 'ねこ');
    await tester.enterText(find.byKey(const Key('entry.gloss')), 'kucing');
    await tester.pump();
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();

    expect(await db.select(db.cards).get(), hasLength(5));
  });

  testWidgets('regenerating all Decoys says when a word is still short', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    final deck = await seedDeck(db);
    Future<void> add(String kanji, String reading, String gloss) async {
      final word = Entry(
        id: 0,
        kanji: kanji,
        reading: reading,
        gloss: gloss,
        glossLanguage: GlossLanguage.id,
      );
      await DriftEntryRepository(db)
          .add(deck.id, word, materialiseCards(word), DateTime.now());
    }

    await add('猫', 'ねこ', 'kucing');
    await showDeck(tester, deck);
    await tester.tap(find.byKey(const Key('deck.openSettings')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('deck.regenerate')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deck.regenerate')));
    await tester.pumpAndSettle();
    expect(find.textContaining('masih kekurangan pengecoh'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await add('犬', 'いぬ', 'anjing');
    await add('鳥', 'とり', 'burung');
    await add('魚', 'さかな', 'ikan');
    await tester.tap(find.byKey(const Key('deck.regenerate')));
    await tester.pumpAndSettle();
    expect(find.text('Pengecoh dibuat ulang.'), findsOneWidget);
  });

  testWidgets('saving a word from the insert flow adds it to the deck', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await seedDeck(db);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
          readingSourceProvider.overrideWithValue(const _EmptyReadingSource()),
        ],
        child: const NaraiApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Test deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deck.addEntry')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('entry.kanji')), '犬');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const Key('entry.reading')), 'いぬ');
    await tester.enterText(find.byKey(const Key('entry.gloss')), 'anjing');
    await tester.pump();
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();

    expect(find.text('犬'), findsOneWidget);
    expect(find.text('いぬ'), findsOneWidget);
    expect(await db.select(db.cards).get(), hasLength(6));
  });
}

class _EmptyReadingSource implements ReadingSource {
  const _EmptyReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async => const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];

  @override
  Future<List<String>> readingsOf(String spelling) async => const [];
}
