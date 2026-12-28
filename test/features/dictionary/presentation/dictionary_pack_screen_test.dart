import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/dictionary/domain/dictionary_release.dart';
import 'package:narai/features/dictionary/domain/dictionary_status.dart';
import 'package:narai/features/settings/data/settings_repository.dart';

import '../../../support/fake_downloads.dart';

void main() {
  late AppDatabase db;
  late FakeDownloads downloads;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    downloads = FakeDownloads();
  });
  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester, {String language = 'en'}) async {
    tester.binding.platformDispatcher.localesTestValue = [Locale(language)];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
          dictionaryServiceProvider.overrideWithValue(downloads),
        ],
        child: const NaraiApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  final confirm = find.byKey(const Key('dictionaryPack.confirm'));

  Future<void> tapConfirm(WidgetTester tester) async {
    await tester.tap(confirm);
    await tester.pumpAndSettle();
  }

  Future<void> passLanguage(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('welcome.next')));
    await tester.pumpAndSettle();
  }

  testWidgets('a choice that cannot be saved stays on the page', (
    tester,
  ) async {
    downloads.failToSave = true;
    await pumpApp(tester);
    await passLanguage(tester);
    await tapConfirm(tester);

    expect(find.byType(SnackBar), findsOneWidget);
    expect(confirm, findsOneWidget);
  });

  for (final language in ['id', 'en']) {
    testWidgets('the full pack can be chosen at 2x text in $language', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpApp(tester, language: language);
      await passLanguage(tester);
      final full = find.byKey(const Key('dictionaryPack.full'));
      await tester.ensureVisible(full);
      await tester.pumpAndSettle();
      await tester.tap(full);
      await tester.pumpAndSettle();
      await tapConfirm(tester);

      expect(downloads.pack, DictionaryPack.full);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Settings switches the pack and can go back', (tester) async {
    downloads
      ..pack = DictionaryPack.n5n1
      ..installedPack = DictionaryPack.n5n1
      ..status = const DictionaryReady('v1');
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.settings')));
    await tester.pumpAndSettle();
    final row = find.byKey(const Key('settings.dictionaryPack'));
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: row, matching: find.text('JLPT N5–N1')),
      findsOneWidget,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(tester.widget<InkWell>(confirm).onTap, isNull);

    await tester.ensureVisible(find.byKey(const Key('dictionaryPack.full')));
    await tester.tap(find.byKey(const Key('dictionaryPack.full')));
    await tester.pumpAndSettle();
    await tapConfirm(tester);
    expect(downloads.pack, DictionaryPack.full);
    expect(find.byKey(const Key('dictionary.downloading')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('dictionaryPack.n5n1')));
    await tester.tap(find.byKey(const Key('dictionaryPack.n5n1')));
    await tester.pumpAndSettle();
    expect(find.text('Keep this dictionary'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('JLPT N5–N1 → Full JMdict'), findsOneWidget);
  });
}
