import 'dart:convert';

import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart'
    show LinearProgressIndicator, SnackBar;
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/data/review_repository.dart';
import 'package:narai/features/review/data/study_repository.dart';
import 'package:narai/features/review/presentation/hanko_stamp.dart';
import 'package:narai/features/settings/data/settings_repository.dart';
import 'package:narai/features/settings/domain/settings.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/core/di/providers.dart';

import '../../../support/review.dart';
import '../../../support/seed.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await seedReviewableEntry(db);
  });

  tearDown(() => db.close());

  Future<int> addReadingDirection({DateTime? buriedUntil}) async {
    final first = (await db.select(db.cards).get()).single;
    return db
        .into(db.cards)
        .insert(
          CardsCompanion.insert(
            entryId: first.entryId,
            promptFace: Face.reading.name,
            answerFace: Face.gloss.name,
            due: first.due.add(const Duration(milliseconds: 1)),
            buriedUntil: Value(buriedUntil),
          ),
        );
  }

  void useLocale(WidgetTester tester, Locale locale) {
    tester.binding.platformDispatcher.localesTestValue = [locale];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
        ],
        child: const NaraiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test deck'));
    await tester.pumpAndSettle();
  }

  testWidgets('reviews a due Card and keeps the Review after restart', (
    tester,
  ) async {
    useLocale(tester, const Locale('id'));

    await pumpApp(tester);

    expect(find.text('猫'), findsOneWidget);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('Pilih arti yang benar'), findsOneWidget);
    for (final option in ['kucing', 'anjing', 'burung', 'ikan']) {
      expect(find.text(option), findsOneWidget);
    }

    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();

    expect(find.text('Benar'), findsOneWidget);
    expect(find.text('Berikutnya'), findsOneWidget);

    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();

    expect(find.text('Ronde 1'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);
    expect(find.bySemanticsLabel('1 dari 1 benar'), findsOneWidget);
    expect(find.text('1 ulasan tersimpan'), findsOneWidget);

    await tester.tap(find.byKey(const Key('review.done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('deck.startReview')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada kartu untuk diulas.'), findsOneWidget);
    expect(find.byType(HankoStamp), findsNothing);
    expect(find.text('1 ulasan tersimpan'), findsOneWidget);
  });

  testWidgets('a double tap on an option saves one Review without an error', (
    tester,
  ) async {
    useLocale(tester, const Locale('id'));

    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('kucing'));
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();

    expect(find.text('Benar'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(await db.select(db.reviewLogs).get(), hasLength(1));
  });

  testWidgets(
    'a wrong Card extends its Round and revisits once in a later Round',
    (tester) async {
      useLocale(tester, const Locale('en'));
      await DriftSettingsRepository(db).save(const AppSettings(roundSize: 1));

      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('deck.startReview')));
      await tester.pumpAndSettle();
      expect(find.text('Round 1'), findsOneWidget);
      expect(find.text('0 / 1 correct'), findsOneWidget);

      await tester.tap(find.text('anjing'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byKey(const Key('review.progress')),
            )
            .value,
        0,
      );

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('0 / 1 correct'), findsOneWidget);

      await tester.tap(find.text('kucing'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 1 correct'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Round 1'), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);
      expect(find.textContaining('1 card remaining'), findsOneWidget);

      await tester.tap(find.text('Next round'));
      await tester.pumpAndSettle();
      expect(find.text('Round 2'), findsOneWidget);

      await tester.tap(find.text('kucing'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Round 2'), findsOneWidget);
      expect(find.text('1/1'), findsOneWidget);
      expect(find.byType(HankoStamp), findsNothing);
      await tester.tap(find.text('Session results'));
      await tester.pumpAndSettle();
      expect(find.text('2 of 3 correct'), findsOneWidget);
      expect(find.byType(HankoStamp), findsOneWidget);
      expect(find.byKey(const Key('review.done')), findsOneWidget);

      final logs = await (db.select(
        db.reviewLogs,
      )..orderBy([(log) => OrderingTerm.asc(log.id)])).get();
      expect(logs.map((log) => log.correct), [false, true, true]);
      expect(logs.map((log) => log.roundNo), [1, 1, 2]);
      final card = (await db.select(db.cards).get()).single;
      expect(
        card.due.difference(logs.last.reviewedAt).inHours,
        inInclusiveRange(23, 25),
      );
    },
  );

  testWidgets('finishing early keeps a wrong Card due for the next session', (
    tester,
  ) async {
    useLocale(tester, const Locale('en'));
    await DriftSettingsRepository(db).save(const AppSettings(roundSize: 1));

    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('anjing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Finish session'));
    await tester.pumpAndSettle();
    expect(find.text('Session finished'), findsOneWidget);
    expect(find.byType(HankoStamp), findsOneWidget);
    final card = (await db.select(db.cards).get()).single;
    expect(card.due.isAfter(DateTime.now()), isFalse);

    await tester.tap(find.byKey(const Key('review.done')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('猫'), findsOneWidget);
    expect(find.text('Choose the correct meaning'), findsOneWidget);

    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    final revisited = (await db.select(db.cards).get()).single;
    expect(
      revisited.due.difference(DateTime.now()).inHours,
      inInclusiveRange(23, 25),
    );
  });

  testWidgets('a Round recap ends the session with its totals', (tester) async {
    useLocale(tester, const Locale('id'));
    await DriftSettingsRepository(db).save(const AppSettings(roundSize: 1));

    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();

    expect(find.text('Ronde 1'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);
    expect(find.bySemanticsLabel('1 dari 1 benar'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);

    await tester.tap(find.byKey(const Key('review.done')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('deck.startReview')), findsOneWidget);
    expect(find.text('Sesi selesai'), findsNothing);
  });

  testWidgets('reopening review does not replay an answered Card', (
    tester,
  ) async {
    useLocale(tester, const Locale('id'));

    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    expect(find.text('Benar'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada kartu untuk diulas.'), findsOneWidget);
    expect(find.byType(HankoStamp), findsNothing);
    expect(find.text('1 ulasan tersimpan'), findsOneWidget);
  });

  testWidgets('background time is excluded from the response time', (
    tester,
  ) async {
    useLocale(tester, const Locale('id'));

    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1500)),
    );
    for (final state in const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();

    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();

    final review = (await db.select(db.reviewLogs).get()).single;
    expect(review.correct, isTrue);
    expect(review.responseMs, lessThan(1000));
  });

  testWidgets('two due directions of one Entry are reviewed independently', (
    tester,
  ) async {
    useLocale(tester, const Locale('id'));
    await addReadingDirection(
      buriedUntil: DateTime.now().add(const Duration(days: 1)),
    );

    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    final firstPrompt = find.text('猫').evaluate().isNotEmpty ? '猫' : 'ねこ';
    final secondPrompt = firstPrompt == '猫' ? 'ねこ' : '猫';
    expect(find.text(firstPrompt), findsOneWidget);
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();

    expect(find.text(secondPrompt), findsOneWidget);
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();

    expect(find.text('Ronde 1'), findsOneWidget);
    expect(find.text('2/2'), findsOneWidget);
    expect(find.text('2 ulasan tersimpan'), findsOneWidget);
  });

  testWidgets('an unanswered direction remains after restarting review', (
    tester,
  ) async {
    useLocale(tester, const Locale('id'));
    await addReadingDirection(
      buriedUntil: DateTime.now().add(const Duration(days: 1)),
    );

    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();
    final unansweredPrompt = find.text('猫').evaluate().isNotEmpty ? 'ねこ' : '猫';
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text(unansweredPrompt), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text(unansweredPrompt), findsOneWidget);
    final cards = await db.select(db.cards).get();
    final answeredFace = unansweredPrompt == 'ねこ'
        ? Face.kanji.name
        : Face.reading.name;
    final answered = cards.firstWhere(
      (card) => card.promptFace == answeredFace,
    );
    final reading = cards.firstWhere(
      (card) => card.promptFace == Face.reading.name,
    );
    expect(answered.due.isAfter(DateTime.now()), isTrue);
    expect(reading.buriedUntil!.isAfter(DateTime.now()), isTrue);
  });

  testWidgets('shows round position and keeps answered actions on screen', (
    tester,
  ) async {
    useLocale(tester, const Locale('en'));
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await DriftSettingsRepository(db).save(const AppSettings(roundSize: 7));

    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('0 / 1 correct'), findsOneWidget);
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();

    expect(find.text('Next').hitTestable(), findsOneWidget);
    final progress = tester.widget<LinearProgressIndicator>(
      find.byKey(const Key('review.progress')),
    );
    expect(progress.value, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the answer bar is the same size for every answer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    useLocale(tester, const Locale('en'));
    const long = 'tenggelam (tak bisa berenang); hanyut oleh arus';

    Future<Size> feedback(String gloss, String choice) async {
      await db.delete(db.reviewLogs).go();
      await db.update(db.entries).write(EntriesCompanion(gloss: Value(gloss)));
      await db
          .update(db.cards)
          .write(
            CardsCompanion(
              due: Value(DateTime.now().subtract(const Duration(minutes: 1))),
            ),
          );
      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('deck.startReview')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      return tester.getSize(find.byKey(const Key('review.bar')));
    }

    final size = await feedback('kucing', 'kucing');
    expect(await feedback('kucing', 'anjing'), size);
    expect(await feedback(long, 'anjing'), size);
  });

  testWidgets('the finished stamp stays still when motion is reduced', (
    tester,
  ) async {
    for (final reduced in [false, true]) {
      await tester.pumpWidget(
        MediaQuery(
          key: UniqueKey(),
          data: MediaQueryData(disableAnimations: reduced),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: HankoStamp(size: 64),
          ),
        ),
      );
      await tester.pump();
      expect(tester.hasRunningAnimations, !reduced);
      await tester.pumpAndSettle();
      expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);
    }
  });

  group('continuing automatically', () {
    // Two due Cards, so there is somewhere to continue to.
    Future<void> startReview(WidgetTester tester, {bool on = true}) async {
      useLocale(tester, const Locale('en'));
      await addReadingDirection();
      await DriftSettingsRepository(db).save(AppSettings(autoAdvance: on));
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('deck.startReview')));
      await tester.pumpAndSettle();
    }

    Future<void> answer(WidgetTester tester, String option) async {
      await tester.tap(find.text(option));
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
    }

    Future<int> logs() async => (await db.select(db.reviewLogs).get()).length;

    testWidgets('a correct answer shows, then moves on', (tester) async {
      await startReview(tester);
      await answer(tester, 'kucing');
      expect(find.text('Correct'), findsOneWidget);
      expect(find.text('Next'), findsNothing);

      var waited = 0;
      while (find.text('Correct').evaluate().isNotEmpty) {
        expect(waited += 50, lessThanOrEqualTo(850));
        await tester.pump(const Duration(milliseconds: 50));
      }

      // A stray second tap does not answer the new Card.
      await tester.tap(find.text('kucing'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(await logs(), 1);
      await answer(tester, 'kucing');
      expect(await logs(), 2);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('a wrong answer waits for Next', (tester) async {
      await startReview(tester);
      await answer(tester, 'anjing');
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.text('Wrong'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
    });

    testWidgets('it is off by default', (tester) async {
      await startReview(tester, on: const AppSettings().autoAdvance);
      await answer(tester, 'kucing');
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.text('Correct'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
    });

    testWidgets('a screen reader keeps Next', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await startReview(tester);
      await answer(tester, 'kucing');
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.text('Correct'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
    });

    testWidgets('leaving the app stops the move', (tester) async {
      await startReview(tester);
      await answer(tester, 'kucing');
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.text('Correct'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
    });

    testWidgets('leaving the review stops the move', (tester) async {
      await startReview(tester);
      await answer(tester, 'kucing');
      await tester.tap(find.byTooltip('Close review'));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('deck.startReview')), findsOneWidget);
    });
  });

  testWidgets('answering moves neither the prompt nor the options', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    useLocale(tester, const Locale('en'));
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();
    const options = ['kucing', 'anjing', 'burung', 'ikan'];
    Rect prompt() => tester.getRect(find.text('猫'));
    Rect geometry(String option) => tester.getRect(reviewOption(option));
    final asked = prompt();
    final before = {for (final option in options) option: geometry(option)};

    await tester.tap(find.text('anjing'));
    await tester.pumpAndSettle();

    expect(prompt(), asked);
    for (final option in options) {
      expect(geometry(option), before[option]);
    }
    expect(find.byTooltip('Report this decoy'), findsNWidgets(3));

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    final askedAgain = prompt();
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    expect(prompt(), askedAgain);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // Each Review shows its Grade, its prompt and its answer side by side.
    Rect first(String text) => tester.getRect(find.text(text).first);
    expect(first('猫').left, greaterThan(first('Again').right));
    expect(first('kucing').left, greaterThan(first('猫').right));
    // The wrong choice is struck out below the answer.
    expect(first('anjing').top, greaterThanOrEqualTo(first('kucing').bottom));
    expect(
      tester.widget<Text>(find.text('anjing')).style!.decoration,
      TextDecoration.lineThrough,
    );

    // Both Reviews are listed; the wrong one comes first.
    expect(find.text('猫'), findsNWidgets(2));
    expect(first('Again').top, lessThan(first('Good').top));
  });

  testWidgets('a round can end before its configured size', (tester) async {
    useLocale(tester, const Locale('id'));
    await DriftSettingsRepository(db)
        .save(const AppSettings(roundSize: 7, dailyReviews: 1));

    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();
    expect(find.text('0 / 1 benar'), findsOneWidget);

    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();

    expect(find.text('Ronde berikutnya'), findsNothing);
    expect(find.byType(HankoStamp), findsOneWidget);
    await tester.tap(find.byKey(const Key('review.done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('deck.startReview')), findsOneWidget);
  });

  testWidgets('finishing early shows a summary before returning', (
    tester,
  ) async {
    useLocale(tester, const Locale('en'));
    await addReadingDirection(
      buriedUntil: DateTime.now().add(const Duration(days: 1)),
    );
    await DriftSettingsRepository(db).save(const AppSettings(roundSize: 1));

    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Next round'), findsOneWidget);
    expect(find.text('Done'), findsNothing);
    expect(find.byType(HankoStamp), findsNothing);
    await tester.tap(find.text('Finish session'));
    await tester.pumpAndSettle();

    expect(find.text('Session finished'), findsOneWidget);
    // The seal stands at the foot of the page.
    final seal = tester.getRect(find.byType(HankoStamp));
    final done = tester.getRect(find.byKey(const Key('review.done')));
    expect(done.top - seal.bottom, inInclusiveRange(0, 40));
    await tester.tap(find.byKey(const Key('review.done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('deck.startReview')), findsOneWidget);
  });

  testWidgets('a missed word opens Edit as it is now', (tester) async {
    useLocale(tester, const Locale('en'));
    await DriftSettingsRepository(db).save(const AppSettings(roundSize: 1));
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();
    // Wrong twice, so the word is missed once with its latest choice.
    for (final choice in ['anjing', 'burung', 'kucing']) {
      await tester.tap(find.text(choice));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Finish session'));
    await tester.pumpAndSettle();

    expect(find.text('1 of 3 correct'), findsOneWidget);
    expect(find.text('1 word you got wrong'), findsOneWidget);
    final choice = tester.getRect(find.text('Your choice burung'));
    final gloss = tester.getRect(find.text('kucing'));
    expect(choice.top, greaterThanOrEqualTo(gloss.bottom));
    expect(choice.left, gloss.left);
    expect(find.textContaining('anjing'), findsNothing);

    // Edit saves what it is given, so it must not get this session's copy.
    await db
        .update(db.entries)
        .write(const EntriesCompanion(gloss: Value('kucing rumah')));
    await tester.tap(find.text('猫'));
    await tester.pumpAndSettle();
    expect(find.text('Edit word'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('entry.gloss')),
        matching: find.text('kucing rumah'),
      ),
      findsOneWidget,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('kucing rumah'), findsOneWidget);

    final entry = (await db.select(db.entries).get()).single;
    await DriftEntryRepository(db).delete(entry.id);
    await tester.tap(find.text('猫'));
    await tester.pumpAndSettle();
    expect(find.text('Edit word'), findsNothing);
    expect(find.text('1 word you got wrong'), findsNothing);
    expect(find.text('Session finished'), findsOneWidget);
  });

  testWidgets('the X leaves at once and keeps what was answered', (
    tester,
  ) async {
    useLocale(tester, const Locale('en'));
    await addReadingDirection();
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('anjing'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Close review'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('deck.startReview')), findsOneWidget);
    expect(await db.select(db.reviewLogs).get(), hasLength(1));
  });

  testWidgets('falls back to English when the device is in English', (
    tester,
  ) async {
    useLocale(tester, const Locale('en'));

    await pumpApp(tester);

    expect(find.text('Test deck'), findsOneWidget);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('Choose the correct meaning'), findsOneWidget);
  });

  Future<void> seedGlossDirection(Face answer, List<String> decoys) async {
    final entry = (await db.select(db.entries).get()).single;
    await db.delete(db.cards).go();
    final at = DateTime.now();
    await db
        .into(db.cards)
        .insert(
          CardsCompanion.insert(
            entryId: entry.id,
            promptFace: Face.gloss.name,
            answerFace: answer.name,
            due: at.subtract(const Duration(minutes: 1)),
          ),
        );
    await db
        .into(db.decoyPools)
        .insert(
          DecoyPoolsCompanion.insert(
            entryId: entry.id,
            face: answer.name,
            items: jsonEncode(decoys),
            status: const Value('ready'),
            source: const Value('test'),
            updatedAt: at,
          ),
        );
  }

  testWidgets('falls back to English for an unsupported device language', (
    tester,
  ) async {
    useLocale(tester, const Locale('ja'));

    await pumpApp(tester);

    expect(find.text('Test deck'), findsOneWidget);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('Choose the correct meaning'), findsOneWidget);
  });

  testWidgets('a Reading answer uses the Reading prompt in both locales', (
    tester,
  ) async {
    for (final (locale, prompt) in const [
      (Locale('en'), 'Choose the correct reading'),
      (Locale('id'), 'Pilih bacaan yang benar'),
    ]) {
      await db.delete(db.reviewLogs).go();
      await db.delete(db.reviewSessions).go();
      await db.delete(db.decoyPools).go();
      await db.delete(db.cards).go();
      await db.delete(db.entries).go();
      await db
          .into(db.entries)
          .insert(
            EntriesCompanion.insert(
              deckId: Value((await db.select(db.decks).get()).single.id),
              writing: 'kanji',
              kanji: '猫',
              reading: 'ねこ',
              gloss: 'kucing',
              createdAt: DateTime.now(),
            ),
          );
      await seedGlossDirection(Face.reading, const ['ねご', 'ねか', 'ねけ']);

      useLocale(tester, locale);
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('deck.startReview')));
      await tester.pumpAndSettle();

      expect(find.text(prompt), findsOneWidget, reason: locale.languageCode);
      expect(find.text('Choose the correct meaning'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('a kanji answer uses the kanji prompt', (tester) async {
    useLocale(tester, const Locale('en'));
    await seedGlossDirection(Face.kanji, const ['犬', '鳥', '魚']);

    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('Choose the correct kanji'), findsOneWidget);
    expect(find.text('Choose the correct meaning'), findsNothing);
  });
}
