import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/core/theme/theme.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/dictionary/domain/dictionary_release.dart';
import 'package:narai/features/dictionary/domain/dictionary_status.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/review/data/review_repository.dart';
import 'package:narai/features/review/data/study_repository.dart';
import 'package:narai/features/settings/data/settings_repository.dart';
import 'package:narai/features/settings/domain/settings.dart';

import '../../support/fake_downloads.dart';

void main() {
  setUpAll(() async {
    // The test font is so wide that every line would wrap.
    final loader = FontLoader(uiFontFamily)
      ..addFont(
        File('assets/fonts/ZenKakuGothicNew-Medium-Latin.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    await loader.load();
  });

  late AppDatabase db;
  late DriftSettingsRepository settings;
  late FakeDownloads downloads;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = DriftSettingsRepository(db);
    downloads = FakeDownloads();
  });
  tearDown(() => db.close());

  Future<void> launch(WidgetTester tester, {String phone = 'en'}) async {
    tester.binding.platformDispatcher.localesTestValue = [Locale(phone)];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    // Drops the page an earlier launch in the same test left open.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
          settingsRepositoryProvider.overrideWithValue(settings),
          dictionaryServiceProvider.overrideWithValue(downloads),
        ],
        child: const NaraiApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('a new phone asks for a language, a dictionary and a Deck', (
    tester,
  ) async {
    await launch(tester, phone: 'en');
    expect(find.text('habit'), findsOneWidget);

    await tap(tester, 'welcome.language.id');
    expect(find.text('kebiasaan'), findsOneWidget);
    expect((await settings.load()).language, isNull);

    await tap(tester, 'welcome.next');
    expect((await settings.load()).language, AppLanguage.id);
    expect(find.text('Pilih kamus'), findsOneWidget);

    await tap(tester, 'dictionaryPack.confirm');
    expect(downloads.pack, DictionaryPack.n5n1);
    expect(find.text('Buat dek pertamamu'), findsOneWidget);
    expect(find.byKey(const Key('dictionary.downloading')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('deck.name')), 'JLPT N5');
    await tester.pumpAndSettle();
    await tap(tester, 'deck.save');
    expect(find.text('Dek'), findsOneWidget);
    expect(find.text('JLPT N5'), findsOneWidget);
  });

  for (final (phone, language) in [
    ('id', AppLanguage.id),
    ('en', AppLanguage.en),
    // Neither of the app's languages.
    ('ja', AppLanguage.en),
  ]) {
    testWidgets('a phone in $phone starts with ${language.name} selected', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await launch(tester, phone: phone);

      for (final option in AppLanguage.values) {
        expect(
          tester.getSemantics(
            find.byKey(Key('welcome.language.${option.name}')),
          ),
          isSemantics(
            isChecked: option == language,
            isInMutuallyExclusiveGroup: true,
          ),
        );
      }
      await tap(tester, 'welcome.next');
      expect((await settings.load()).language, language);
      semantics.dispose();
    });
  }

  testWidgets(
    'closing the app halfway continues at the first unfinished page',
    (tester) async {
      await launch(tester, phone: 'en');
      await tap(tester, 'welcome.language.id');
      await tap(tester, 'welcome.next');

      await launch(tester, phone: 'en');
      expect(find.text('Pilih kamus'), findsOneWidget);
      await tap(tester, 'dictionaryPack.confirm');

      await launch(tester, phone: 'en');
      expect(find.text('Buat dek pertamamu'), findsOneWidget);
    },
  );

  for (final system in [false, true]) {
    testWidgets('${system ? 'the phone' : 'the page'} goes back to the '
        'language from the dictionary', (tester) async {
      await settings.save(const AppSettings(language: AppLanguage.id));
      await launch(tester, phone: 'en');

      if (system) {
        await tester.binding.handlePopRoute();
      } else {
        await tester.tap(find.byType(BackButton));
      }
      await tester.pumpAndSettle();
      expect(find.text('kebiasaan'), findsOneWidget);
      expect(find.text('Pilih kamus'), findsNothing);

      await tap(tester, 'welcome.language.en');
      await tap(tester, 'welcome.next');
      expect(find.text('Choose a dictionary'), findsOneWidget);
      expect((await settings.load()).language, AppLanguage.en);
    });
  }

  for (final (name, size, text, option) in [
    ('a small phone', const Size(360, 640), 1.0, 'en'),
    ('a phone at 200% text', const Size(360, 780), 2.0, 'id'),
    ('landscape', const Size(780, 360), 1.0, 'id'),
  ]) {
    testWidgets('$name shows $option without scrolling', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await launch(tester);

      final bar = tester.getTopLeft(find.byKey(const Key('welcome.next'))).dy;
      final choice = find.byKey(Key('welcome.language.$option'));
      expect(tester.getCenter(choice).dy, lessThan(bar));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a double tap on Continue does not choose the dictionary too', (
    tester,
  ) async {
    await launch(tester);
    final bar = tester.getCenter(find.byKey(const Key('welcome.next')));
    await tester.tapAt(bar);
    for (var frame = 0; frame < 6; frame++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(find.byKey(const Key('dictionaryPack.confirm')), findsOneWidget);
    await tester.tapAt(bar);
    await tester.pumpAndSettle();

    expect(downloads.pack, isNull);
    expect(find.text('Choose a dictionary'), findsOneWidget);

    await tester.tapAt(bar);
    await tester.pumpAndSettle();
    expect(downloads.pack, DictionaryPack.n5n1);
  });

  testWidgets('a phone that already has a dictionary skips both pages', (
    tester,
  ) async {
    downloads
      ..pack = DictionaryPack.full
      ..installedPack = DictionaryPack.full
      ..status = const DictionaryReady('v1-full');
    await launch(tester);

    expect(find.text('Create your first deck'), findsOneWidget);
    expect((await settings.load()).language, isNull);
  });

  testWidgets('a language that cannot be saved stays on the page', (
    tester,
  ) async {
    await launch(tester);
    await db.customStatement('DROP TABLE settings');
    await tap(tester, 'welcome.next');

    expect(find.text('Could not save the settings.'), findsOneWidget);
    expect(find.text('habit'), findsOneWidget);
  });

  testWidgets('the first Deck page mentions waiting only during a download', (
    tester,
  ) async {
    final waiting = find.text(
      'You can start adding words while you wait for the dictionary.',
    );
    await launch(tester);
    await tap(tester, 'welcome.next');
    await tap(tester, 'dictionaryPack.confirm');
    expect(waiting, findsOneWidget);

    await tester.enterText(find.byKey(const Key('deck.name')), 'JLPT N5');
    downloads.emit(const DictionaryUnavailable(DictionaryProblem.paused));
    await tester.pumpAndSettle();
    expect(waiting, findsNothing);
    expect(find.byKey(const Key('dictionary.paused')), findsOneWidget);

    downloads.emit(const DictionaryReady('v1'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dictionary.paused')), findsNothing);
    // What was typed meanwhile is still there.
    expect(find.text('JLPT N5'), findsOneWidget);
  });
}
