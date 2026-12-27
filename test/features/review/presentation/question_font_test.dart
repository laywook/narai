import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Card;
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/core/theme/question_font.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/data/review_repository.dart';
import 'package:narai/features/review/data/study_repository.dart';
import 'package:narai/features/settings/data/settings_repository.dart';
import 'package:narai/features/settings/domain/settings.dart';

import '../../../support/review.dart';
import '../../../support/seed.dart';

class _LoadedFontController extends QuestionFontController {
  @override
  String? familyFor(QuestionFont setting) =>
      setting == QuestionFont.mincho ? minchoFontFamily : null;
}

/// Presents Cards in due order, so a test can choose which comes first.
class _OrderedStudyRepository extends DriftStudyRepository {
  const _OrderedStudyRepository(super.db);

  @override
  Future<List<Card>> dueCards(
    DateTime now, {
    int? deckId,
    bool shuffled = false,
  }) => super.dueCards(now, deckId: deckId);
}

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await seedReviewableEntry(db);
  });

  tearDown(() => db.close());

  Future<void> pumpReview(WidgetTester tester) async {
    final fontController = _LoadedFontController();
    addTearDown(fontController.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          questionFontControllerProvider.overrideWithValue(fontController),
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          studyRepositoryProvider.overrideWithValue(
            _OrderedStudyRepository(db),
          ),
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
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();
  }

  String? optionFamily(WidgetTester tester, String label) {
    return tester.widget<Text>(reviewOption(label)).style?.fontFamily;
  }

  testWidgets('kanji prompt uses Mincho while gloss options stay system', (
    tester,
  ) async {
    await pumpReview(tester);

    final prompt = tester.widget<Text>(find.text('猫'));
    expect(prompt.style?.fontFamily, minchoFontFamily);
    expect(prompt.style?.locale, const Locale('ja'));
    expect(prompt.style?.fontWeight, FontWeight.w400);
    final optionContext = tester.element(find.text('kucing'));
    final systemFamily = Theme.of(optionContext)
        .textTheme
        .titleMedium
        ?.fontFamily;
    expect(optionFamily(tester, 'kucing'), systemFamily);
    expect(optionFamily(tester, 'anjing'), systemFamily);
  });

  testWidgets('gloss prompt stays system while kanji options use Mincho', (
    tester,
  ) async {
    await db.delete(db.cards).go();
    final entry = (await db.select(db.entries).get()).single;
    final now = DateTime.now();
    await db
        .into(db.cards)
        .insert(
          CardsCompanion.insert(
            entryId: entry.id,
            promptFace: Face.gloss.name,
            answerFace: Face.kanji.name,
            due: now.subtract(const Duration(minutes: 1)),
          ),
        );
    await db
        .into(db.decoyPools)
        .insert(
          DecoyPoolsCompanion.insert(
            entryId: entry.id,
            face: Face.kanji.name,
            items: jsonEncode(['犬', '鳥', '魚']),
            status: const Value('ready'),
            source: const Value('test'),
            updatedAt: now,
          ),
        );

    await pumpReview(tester);

    final prompt = tester.widget<Text>(find.text('kucing'));
    final systemFamily = Theme.of(tester.element(find.text('kucing')))
        .textTheme
        .displayLarge
        ?.fontFamily;
    expect(prompt.style?.fontFamily, systemFamily);
    expect(prompt.style?.locale, isNull);
    expect(optionFamily(tester, '猫'), minchoFontFamily);
  });

  testWidgets('gloss options never flash the previous Card\'s Mincho', (
    tester,
  ) async {
    await db.delete(db.cards).go();
    final entry = (await db.select(db.entries).get()).single;
    final now = DateTime.now();
    Future<int> addCard(Face prompt, Face answer, int minutesAgo) => db
        .into(db.cards)
        .insert(
          CardsCompanion.insert(
            entryId: entry.id,
            promptFace: prompt.name,
            answerFace: answer.name,
            due: now.subtract(Duration(minutes: minutesAgo)),
          ),
        );
    // The kanji options come first.
    await addCard(Face.reading, Face.kanji, 2);
    await addCard(Face.kanji, Face.gloss, 1);
    await db
        .into(db.decoyPools)
        .insert(
          DecoyPoolsCompanion.insert(
            entryId: entry.id,
            face: Face.kanji.name,
            items: jsonEncode(['犬', '鳥', '魚']),
            status: const Value('ready'),
            source: const Value('test'),
            updatedAt: now,
          ),
        );

    await pumpReview(tester);
    await tester.tap(find.text('猫'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    for (var i = 0; i < 20 && find.text('anjing').evaluate().isEmpty; i++) {
      await tester.pump();
    }

    final rendered = tester.widget<RichText>(
      find.descendant(of: find.text('anjing'), matching: find.byType(RichText)),
    );
    expect(rendered.text.style?.fontFamily, isNot(minchoFontFamily));
  });

  testWidgets('a long reading prompt shrinks to stay on one line', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const reading = 'けいざいがくぶのせんせい';
    final entry = (await db.select(db.entries).get()).single;
    await (db.update(db.entries)..where((row) => row.id.equals(entry.id)))
        .write(const EntriesCompanion(reading: Value(reading)));
    final card = (await db.select(db.cards).get()).single;
    await (db.update(db.cards)..where((row) => row.id.equals(card.id))).write(
      CardsCompanion(promptFace: Value(Face.reading.name)),
    );

    await pumpReview(tester);

    final prompt = tester.widget<Text>(find.text(reading));
    expect(prompt.maxLines, 1);
    final fitted = tester.widget<FittedBox>(
      find
          .ancestor(of: find.text(reading), matching: find.byType(FittedBox))
          .first,
    );
    expect(fitted.fit, BoxFit.scaleDown);
    final drawn = tester.getRect(find.text(reading));
    expect(drawn.left, greaterThanOrEqualTo(24));
    expect(drawn.right, lessThanOrEqualTo(336));
    expect(tester.takeException(), isNull);
  });

  Future<void> seedGlossPrompt(String gloss) async {
    final entry = (await db.select(db.entries).get()).single;
    await (db.update(db.entries)..where((row) => row.id.equals(entry.id)))
        .write(EntriesCompanion(gloss: Value(gloss)));
    final card = (await db.select(db.cards).get()).single;
    await (db.update(db.cards)..where((row) => row.id.equals(card.id))).write(
      CardsCompanion(
        promptFace: Value(Face.gloss.name),
        answerFace: Value(Face.kanji.name),
      ),
    );
    await db
        .into(db.decoyPools)
        .insert(
          DecoyPoolsCompanion.insert(
            entryId: entry.id,
            face: Face.kanji.name,
            items: jsonEncode(['犬', '鳥', '魚']),
            status: const Value('ready'),
            source: const Value('test'),
            updatedAt: DateTime.now(),
          ),
        );
  }

  testWidgets('wrong-answer feedback shows the answer in the question font', (
    tester,
  ) async {
    await seedGlossPrompt('kucing');
    await pumpReview(tester);
    await tester.ensureVisible(find.text('犬'));
    await tester.tap(find.text('犬'));
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsLabel(
        'Wrong. The correct answer is: 猫. '
        'Comes back at the end of the round',
      ),
      findsOneWidget,
    );
    // The answer, uncovered above the prompt, and its option.
    final answers = tester.widgetList<Text>(find.text('猫'));
    expect(answers, hasLength(2));
    for (final answer in answers) {
      expect(answer.style!.fontFamily, minchoFontFamily);
      expect(answer.style!.locale, const Locale('ja'));
    }
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('a long Gloss prompt shrinks and keeps its size at ${scale}x', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const gloss = 'tenggelam (tak bisa berenang); hanyut oleh arus';
      expect(gloss.length, inInclusiveRange(46, 48));
      await seedGlossPrompt(gloss);

      await pumpReview(tester);

      final size = tester.widget<Text>(find.text(gloss)).style!.fontSize!;
      expect(size, inInclusiveRange(24, 36));
      if (scale == 1) {
        for (final option in ['猫', '犬', '鳥', '魚']) {
          expect(find.text(option).hitTestable(), findsOneWidget);
        }
      }
      await tester.ensureVisible(find.text('猫'));
      await tester.pumpAndSettle();
      await tester.tap(reviewOption('猫'));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.text(gloss)).style!.fontSize, size);
      expect(find.text('Next').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a short Gloss prompt uses the largest Gloss size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await seedGlossPrompt('air');
    await pumpReview(tester);
    expect(tester.widget<Text>(find.text('air')).style!.fontSize, 84);
  });
}
