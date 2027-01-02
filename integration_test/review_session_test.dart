import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/deck/domain/deck.dart';
import 'package:narai/features/dictionary/domain/dictionary.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/data/review_repository.dart';
import 'package:narai/features/review/data/study_repository.dart';
import 'package:narai/features/settings/data/settings_repository.dart';
import 'package:narai/features/settings/domain/settings.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await _seedReview(db);
    await DriftSettingsRepository(db).save(const AppSettings(roundSize: 1));
  });

  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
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
  }

  testWidgets('runs a review Round and keeps the answer', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('猫'), findsOneWidget);
    expect(find.text('Choose the correct meaning'), findsOneWidget);

    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    expect(find.text('Correct'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Round 1'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);
    expect(find.text('1 review saved'), findsOneWidget);

    await tester.tap(find.byKey(const Key('review.done')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('deck.startReview')), findsOneWidget);

    final log = (await db.select(db.reviewLogs).get()).single;
    expect(log.correct, isTrue);
    expect(log.sessionId, isNotNull);
    expect(log.roundNo, 1);
  });

  testWidgets('a wrong Card repeats, then takes a slot in a later Round', (
    tester,
  ) async {
    await _seedEntry(
      db,
      (await db.select(db.decks).get()).single.id,
      const Entry(
        id: 0,
        kanji: '虎',
        reading: 'とら',
        gloss: 'harimau',
        glossLanguage: GlossLanguage.id,
      ),
    );
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    // The session order is random, so answer whichever Card is showing.
    Future<void> answer({required bool correctly}) async {
      final gloss = find.text('猫').evaluate().isNotEmpty ? 'kucing' : 'harimau';
      await tester.tap(find.text(correctly ? gloss : 'burung'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }

    await answer(correctly: false);
    await answer(correctly: true);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.textContaining('2 cards remaining'), findsOneWidget);

    await tester.tap(find.text('Next round'));
    await tester.pumpAndSettle();
    await answer(correctly: true);
    expect(find.text('1/1'), findsOneWidget);
    expect(find.textContaining('1 card remaining'), findsOneWidget);

    await tester.tap(find.text('Next round'));
    await tester.pumpAndSettle();
    await answer(correctly: true);
    expect(find.text('1/1'), findsOneWidget);
    await tester.tap(find.text('Session results'));
    await tester.pumpAndSettle();
    expect(find.text('1 word you got wrong'), findsOneWidget);
    expect(find.byKey(const Key('review.done')), findsOneWidget);

    final logs = await db.select(db.reviewLogs).get();
    expect(logs.map((log) => log.roundNo), [1, 1, 2, 3]);
    expect(logs[1].cardId, logs[0].cardId);
    expect({logs[2].cardId, logs[3].cardId}, hasLength(2));
    final tomorrow = DateTime.now().add(const Duration(hours: 23));
    for (final id in {for (final log in logs) log.cardId}) {
      final card = await (db.select(
        db.cards,
      )..where((row) => row.id.equals(id))).getSingle();
      expect(card.due.isAfter(tomorrow), isTrue);
    }
  });

  testWidgets('a wrong Card can be reviewed again after the daily limit', (
    tester,
  ) async {
    await _seedEntry(
      db,
      (await db.select(db.decks).get()).single.id,
      const Entry(
        id: 0,
        kanji: '虎',
        reading: 'とら',
        gloss: 'harimau',
        glossLanguage: GlossLanguage.id,
      ),
    );
    await DriftSettingsRepository(db)
        .save(const AppSettings(roundSize: 1, dailyReviews: 1));
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    final cat = find.text('猫').evaluate().isNotEmpty;
    final prompt = cat ? '猫' : '虎';
    Future<void> answer(String option) async {
      expect(find.text(prompt), findsOneWidget);
      await tester.tap(find.text(option));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }

    // The wrong answer uses up the limit, yet the Card returns this Round.
    await answer('burung');
    await answer(cat ? 'kucing' : 'harimau');
    expect(find.textContaining('1 card remaining'), findsOneWidget);
    await tester.tap(find.text('Finish session'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('review.done')));
    await tester.pumpAndSettle();

    // A new session still asks it, and only it.
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();
    await answer(cat ? 'kucing' : 'harimau');
    expect(find.textContaining('Daily review limit reached.'), findsOneWidget);
    final logs = await db.select(db.reviewLogs).get();
    expect(logs, hasLength(3));
    expect({for (final log in logs) log.cardId}, hasLength(1));
  });
}

Future<void> _seedReview(AppDatabase db) async {
  final deck = await DriftDeckRepository(
    db,
  ).create(name: 'Test deck', language: GlossLanguage.id, now: DateTime.now());
  const entry = Entry(
    id: 0,
    kanji: '猫',
    reading: 'ねこ',
    gloss: 'kucing',
    glossLanguage: GlossLanguage.id,
  );
  await _seedEntry(db, deck.id, entry);
}

/// One due kanji→gloss Card with a ready gloss pool; the other directions are
/// scheduled for later so the UI test always sees the kanji and its gloss.
Future<void> _seedEntry(AppDatabase db, int deckId, Entry entry) async {
  final now = DateTime.now();
  final saved = await DriftEntryRepository(db)
      .add(deckId, entry, materialiseCards(entry), now);

  for (final face in Face.values) {
    await db
        .into(db.decoyPools)
        .insert(
          DecoyPoolsCompanion.insert(
            entryId: saved.id,
            face: face.name,
            lang: Value(face == Face.gloss ? GlossLanguage.id.name : ''),
            items: jsonEncode(_decoys(face)),
            status: const Value('ready'),
            source: const Value('test'),
            updatedAt: now,
          ),
        );
  }

  final cards = await (db.select(
    db.cards,
  )..where((card) => card.entryId.equals(saved.id))).get();
  for (final card in cards) {
    final isTarget =
        card.promptFace == Face.kanji.name &&
        card.answerFace == Face.gloss.name;
    await (db.update(db.cards)..where((row) => row.id.equals(card.id))).write(
      CardsCompanion(
        due: Value(
          isTarget
              ? now.subtract(const Duration(hours: 1))
              : now.add(const Duration(days: 1)),
        ),
      ),
    );
  }
}

List<String> _decoys(Face face) => switch (face) {
  Face.kanji => const ['犬', '鳥', '魚'],
  Face.reading => const ['いぬ', 'とり', 'さかな'],
  Face.gloss => const ['anjing', 'burung', 'ikan'],
};

class _EmptyReadingSource implements ReadingSource {
  const _EmptyReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async => const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];

  @override
  Future<List<String>> readingsOf(String spelling) async => const [];
}
