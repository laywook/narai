import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/core/widgets/page_body.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/deck/domain/deck.dart';
import 'package:narai/features/deck/presentation/deck_list_screen.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/data/review_repository.dart';
import 'package:narai/features/review/data/study_repository.dart';
import 'package:narai/features/settings/data/settings_repository.dart';
import 'package:narai/features/settings/domain/reminder.dart';
import 'package:narai/features/settings/domain/settings.dart';

import '../../../support/seed.dart';

const _createButton = Key('deck.create');
const _nameField = Key('deck.name');
const _saveButton = Key('deck.save');

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  Future<void> pumpApp(
    WidgetTester tester, {
    ReminderService? reminders,
  }) async {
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
          reminderServiceProvider.overrideWithValue(reminders),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          home: const DeckListScreen(),
          routes: naraiRoutes(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a fresh install has no Deck and offers to create one', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('Buat dek pertamamu'), findsOneWidget);
    expect(find.byKey(_nameField), findsOneWidget);
    expect(await db.select(db.decks).get(), isEmpty);
    expect(await db.select(db.cards).get(), isEmpty);
  });

  testWidgets('About is reachable before any Deck exists', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('deck.settings')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('settings.about')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.about')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Zen Old Mincho'), findsOneWidget);
    expect(find.textContaining('SIL Open Font License'), findsOneWidget);
  });

  testWidgets('a Deck needs a name and starts in the app language', (
    tester,
  ) async {
    await pumpApp(tester);

    InkWell save() => tester.widget<InkWell>(find.byKey(_saveButton));
    expect(save().onTap, isNull);
    await tester.enterText(find.byKey(_nameField), '  ');
    await tester.pump();
    expect(save().onTap, isNull);

    await tester.enterText(find.byKey(_nameField), 'Bahasa');
    await tester.pump();
    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    expect(find.text('Bahasa'), findsOneWidget);
    expect(find.text('0 kata'), findsOneWidget);
    // Once for the Deck and once for all of them.
    expect(find.text('Tidak ada kartu hari ini'), findsNWidgets(2));
    expect(
      (await DriftDeckRepository(db).all(DateTime.now())).single.deck.language,
      GlossLanguage.id,
    );
  });

  testWidgets('a later Deck uses the same form, in another language', (
    tester,
  ) async {
    await seedDeck(db, name: 'Bahasa');
    await pumpApp(tester);
    await tester.tap(find.byKey(_createButton));
    await tester.pumpAndSettle();
    expect(find.text('Buat dek pertamamu'), findsNothing);

    await tester.enterText(find.byKey(_nameField), 'English');
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('deck.language.en')));
    await tester.tap(find.byKey(const Key('deck.language.en')));
    await tester.pump();
    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    expect(find.text('Bahasa'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(
      {
        for (final summary in await DriftDeckRepository(db).all(DateTime.now()))
          summary.deck.name: summary.deck.language,
      },
      {'Bahasa': GlossLanguage.id, 'English': GlossLanguage.en},
    );
  });

  testWidgets('a second Deck can show a different language', (tester) async {
    final decks = DriftDeckRepository(db);
    await decks.create(
      name: 'Bahasa',
      language: GlossLanguage.id,
      now: DateTime.now(),
    );
    await decks.create(
      name: 'English',
      language: GlossLanguage.en,
      now: DateTime.now(),
    );
    await pumpApp(tester);

    expect(find.text('Bahasa'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('0 kata, arti dalam bahasa Inggris'), findsOneWidget);
  });

  testWidgets('a due Deck can be reviewed directly from the list', (
    tester,
  ) async {
    final deck = await seedReviewableEntry(db);
    await pumpApp(tester);

    expect(find.text('Ulas 1 kartu'), findsOneWidget);
    expect(find.text('1 kartu untuk diulas hari ini'), findsOneWidget);
    await tester.tap(find.byKey(Key('deck.review.${deck.id}')));
    await tester.pumpAndSettle();

    expect(find.text('Pilih arti yang benar'), findsOneWidget);
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('review.done')));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada kartu hari ini'), findsNWidgets(2));
    expect(find.byKey(Key('deck.review.${deck.id}')), findsNothing);
  });

  testWidgets('a due Card that is still locked does not show as due', (
    tester,
  ) async {
    final deck = await seedReviewableEntry(db);
    final now = DateTime.now();
    final prompt = (await db.select(db.cards).get()).single;
    await (db.update(db.cards)..where((row) => row.id.equals(prompt.id))).write(
      CardsCompanion(due: Value(now.add(const Duration(days: 1)))),
    );
    await db
        .into(db.decoyPools)
        .insert(
          DecoyPoolsCompanion.insert(
            entryId: prompt.entryId,
            face: Face.kanji.name,
            items: jsonEncode(['犬', '鳥', '魚']),
            status: const Value('ready'),
            updatedAt: now,
          ),
        );
    await db
        .into(db.cards)
        .insert(
          CardsCompanion.insert(
            entryId: prompt.entryId,
            promptFace: Face.gloss.name,
            answerFace: Face.kanji.name,
            due: now.subtract(const Duration(minutes: 1)),
          ),
        );

    await pumpApp(tester);

    expect(find.text('Tidak ada kartu hari ini'), findsNWidgets(2));
    expect(find.byKey(Key('deck.review.${deck.id}')), findsNothing);
  });

  testWidgets('an Entry and its Deck are deleted only once confirmed', (
    tester,
  ) async {
    await seedReviewableEntry(db);
    final scheduler = _CountingScheduler();
    await pumpApp(
      tester,
      reminders: ReminderService(
        study: DriftStudyRepository(db),
        scheduler: scheduler,
      ),
    );
    await tester.tap(find.text('Test deck'));
    await tester.pumpAndSettle();

    final confirm = find.byKey(const Key('sheet.confirm'));
    final word = find.text('猫');

    Future<void> tapAtBottom(Key key) async {
      await tester.scrollUntilVisible(
        find.byKey(key),
        300,
        // Not the text fields, which scroll too.
        scrollable: find
            .descendant(
              of: find.byType(PageBody).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
    }

    Future<void> cancelAndGoBack() async {
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await tester.tap(word);
    await tester.pumpAndSettle();
    await tapAtBottom(const Key('entry.delete'));
    expect(find.text('Hapus 猫?'), findsOneWidget);
    await cancelAndGoBack();
    expect(await db.select(db.entries).get(), hasLength(1));

    await tester.tap(find.byKey(const Key('deck.openSettings')));
    await tester.pumpAndSettle();
    await tapAtBottom(const Key('deck.delete'));
    expect(find.text('Hapus Test deck?'), findsOneWidget);
    expect(find.textContaining('1 kata di dalamnya'), findsOneWidget);
    await cancelAndGoBack();
    expect(await db.select(db.decks).get(), hasLength(1));
    expect(scheduler.cancelled, 0);

    await tester.tap(word);
    await tester.pumpAndSettle();
    await tapAtBottom(const Key('entry.delete'));
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('0 kata, arti dalam bahasa Indonesia'), findsOneWidget);
    expect(await db.select(db.entries).get(), isEmpty);
    expect(scheduler.cancelled, 1);

    await tester.tap(find.byKey(const Key('deck.openSettings')));
    await tester.pumpAndSettle();
    await tapAtBottom(const Key('deck.delete'));
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('Buat dek pertamamu'), findsOneWidget);
    expect(await db.select(db.decks).get(), isEmpty);
    expect(scheduler.cancelled, 2);
  });

  testWidgets('the total for today keeps to the limit all Decks share', (
    tester,
  ) async {
    await seedReviewableEntry(db);
    await seedReviewableEntry(db);
    await DriftSettingsRepository(db)
        .save(const AppSettings(dailyNewEntries: 1));
    await pumpApp(tester);

    // Either Deck may use the one new word left, but not both.
    expect(find.text('Ulas 1 kartu'), findsNWidgets(2));
    expect(find.text('1 kartu untuk diulas hari ini'), findsOneWidget);
  });
}

class _CountingScheduler implements ReminderScheduler {
  int cancelled = 0;

  @override
  Future<void> cancel() async => cancelled++;

  @override
  Future<bool> ensurePermission({bool request = false}) async => true;

  @override
  Future<void> schedule(
    DateTime at, {
    required int dueCount,
    required bool daily,
    AppLanguage? language,
  }) async {}
}
