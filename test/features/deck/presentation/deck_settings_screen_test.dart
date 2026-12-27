import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/deck/domain/deck.dart';
import 'package:narai/features/deck/presentation/deck_settings_screen.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/settings/data/settings_repository.dart';
import 'package:narai/features/settings/domain/settings.dart';

const _saveButton = Key('settings.save');

void main() {
  late AppDatabase db;
  late Deck deck;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    deck = await DriftDeckRepository(
      db,
    ).create(name: 'Bahasa', language: GlossLanguage.id, now: DateTime.now());
  });

  tearDown(() => db.close());

  Future<void> pumpSettings(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          home: DeckSettingsScreen(deck: deck),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the Deck language is shown read-only with the reason', (
    tester,
  ) async {
    await pumpSettings(tester);

    expect(
      find.text(
        'Arti dalam bahasa Indonesia. Untuk bahasa lain, buat dek baru.',
      ),
      findsOneWidget,
    );
    expect(find.byType(DropdownButtonFormField<GlossLanguage>), findsNothing);
  });

  testWidgets('saving persists the directions', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.byKey(const Key('direction.kanji.reading')));
    await tester.pump();
    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    final storedDeck = (await DriftDeckRepository(db).all(DateTime.now()))
        .single
        .deck;
    expect(storedDeck.enabledDirections, hasLength(5));
    expect(
      storedDeck.enabledDirections,
      isNot(contains(const CardDirection(Face.kanji, Face.reading))),
    );
  });

  testWidgets('the last direction cannot be turned off', (tester) async {
    await pumpSettings(tester);

    for (final direction in allCardDirections) {
      await tester.tap(
        find.byKey(
          Key('direction.${direction.prompt.name}.${direction.answer.name}'),
        ),
      );
    }
    await tester.pumpAndSettle();
    expect(find.text('Biarkan setidaknya satu arah aktif.'), findsOneWidget);
    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    final storedDeck = (await DriftDeckRepository(db).all(DateTime.now()))
        .single
        .deck;
    expect(storedDeck.enabledDirections, [allCardDirections.last]);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('each direction is named for screen readers at $scale', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.view
        ..physicalSize = const Size(360, 640)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpSettings(tester);

      final direction = find.byKey(const Key('direction.kanji.reading'));
      await tester.scrollUntilVisible(direction, 100);
      final node = find.semantics.byLabel('kanji ke bacaan');
      expect(node, isSemantics(hasCheckedState: true, isChecked: true));
      await tester.tap(direction);
      await tester.pumpAndSettle();
      expect(node, isSemantics(hasCheckedState: true, isChecked: false));
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }

  testWidgets('saving a Deck keeps the settings it does not show', (
    tester,
  ) async {
    final repository = DriftSettingsRepository(db);
    await repository.save(
      const AppSettings(autoAdvance: true, coverAnswers: false),
    );
    await pumpSettings(tester);

    await tester.tap(find.byKey(const Key('settings.save')));
    await tester.pumpAndSettle();

    final stored = await repository.load();
    expect(stored.autoAdvance, isTrue);
    expect(stored.coverAnswers, isFalse);
  });
}
