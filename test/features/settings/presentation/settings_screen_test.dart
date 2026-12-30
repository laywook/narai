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
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/review/data/review_repository.dart';
import 'package:narai/features/review/data/study_repository.dart';
import 'package:narai/features/settings/data/settings_repository.dart';
import 'package:narai/features/settings/domain/reminder.dart';
import 'package:narai/features/settings/domain/settings.dart';

import '../../../support/seed.dart';

void main() {
  setUpAll(() async {
    // The test font is so wide that choices side by side would be stacked.
    final loader = FontLoader(uiFontFamily)
      ..addFont(
        File('assets/fonts/ZenKakuGothicNew-Medium-Latin.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    await loader.load();
  });

  late AppDatabase db;
  late DriftSettingsRepository stored;
  late _FakeScheduler scheduler;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    stored = DriftSettingsRepository(db);
    scheduler = _FakeScheduler();
  });
  tearDown(() => db.close());

  Future<void> pumpApp(
    WidgetTester tester, {
    SettingsRepository? settings,
  }) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          settingsRepositoryProvider.overrideWithValue(settings ?? stored),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
          reminderServiceProvider.overrideWithValue(
            ReminderService(
              study: DriftStudyRepository(db),
              reviews: DriftReviewRepository(db),
              scheduler: scheduler,
            ),
          ),
        ],
        child: const NaraiApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('deck.settings')));
    await tester.pumpAndSettle();
  }

  Future<void> showTop(WidgetTester tester) async {
    final page = find.byType(Scrollable).first;
    tester.state<ScrollableState>(page).position.jumpTo(0);
    await tester.pumpAndSettle();
  }

  Future<void> show(WidgetTester tester, String key) async {
    await showTop(tester);
    await tester.scrollUntilVisible(
      find.byKey(Key(key)),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await show(tester, key);
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String key, String text) async {
    await show(tester, key);
    await tester.enterText(find.byKey(Key(key)), text);
  }

  String shown(WidgetTester tester, String key) =>
      tester.widget<TextField>(find.byKey(Key(key))).controller!.text;

  testWidgets('theme and question font apply at once and survive a restart', (
    tester,
  ) async {
    await pumpApp(tester);
    await openSettings(tester);

    await tapKey(tester, 'settings.theme.dark');
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await tapKey(tester, 'settings.questionFont.textbook');
    await tapKey(tester, 'settings.autoAdvance');

    final saved = await stored.load();
    expect(saved.theme, ThemeSetting.dark);
    expect(saved.questionFont, QuestionFont.textbook);
    expect(saved.autoAdvance, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpApp(tester);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    await openSettings(tester);
    expect(
      tester.getSemantics(
        find.byKey(const Key('settings.questionFont.textbook')),
      ),
      isSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
    );
  });

  testWidgets('review settings are saved, even one typed just before leaving', (
    tester,
  ) async {
    await pumpApp(tester);
    await openSettings(tester);

    await type(tester, 'settings.newEntries', '12');
    await type(tester, 'settings.reviews', '150');
    await type(tester, 'settings.roundSize', '11');
    await type(tester, 'settings.leechThreshold', '5');
    await type(tester, 'settings.unlockStability', '2,5');
    await tapKey(tester, 'settings.dayBoundary');
    await tester.ensureVisible(find.text('03.00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('03.00'));
    await tester.pumpAndSettle();
    await type(tester, 'settings.roundSize', '9');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    final saved = await stored.load();
    expect(saved.dailyNewEntries, 12);
    expect(saved.dailyReviews, 150);
    expect(saved.roundSize, 9);
    expect(saved.leechThreshold, 5);
    expect(saved.unlockStability, 2.5);
    expect(saved.dayBoundaryHour, 3);

    await openSettings(tester);
    await show(tester, 'settings.roundSize');
    expect(shown(tester, 'settings.roundSize'), '9');
  });

  testWidgets('an invalid number returns to the last value', (tester) async {
    await pumpApp(tester);
    await openSettings(tester);

    await type(tester, 'settings.roundSize', '0');
    await type(tester, 'settings.leechThreshold', '');
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pumpAndSettle();

    await show(tester, 'settings.roundSize');
    expect(shown(tester, 'settings.roundSize'), '7');
    await show(tester, 'settings.leechThreshold');
    expect(shown(tester, 'settings.leechThreshold'), '8');
    final saved = await stored.load();
    expect(saved.roundSize, 7);
    expect(saved.leechThreshold, 8);
  });

  testWidgets('a new limit shows on Home right away', (tester) async {
    await seedReviewableEntry(db);
    await seedReviewableEntry(db);
    await stored.save(const AppSettings(dailyNewEntries: 1));
    await pumpApp(tester);
    expect(find.text('1 kartu untuk diulas hari ini'), findsOneWidget);

    await openSettings(tester);
    await show(tester, 'settings.newEntries');
    await tester.tap(find.byTooltip('Tambah: Kata baru per hari'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('2 kartu untuk diulas hari ini'), findsOneWidget);
  });

  testWidgets('the app follows the phone language until one is chosen', (
    tester,
  ) async {
    await seedReviewableEntry(db);
    await stored.save(const AppSettings(reminderEnabled: true));
    await pumpApp(tester);
    await openSettings(tester);
    expect(find.text('Pengaturan'), findsOneWidget);
    await tapKey(tester, 'settings.theme.dark');
    expect((await stored.load()).language, isNull);
    expect(scheduler.languages.last, isNull);

    await tapKey(tester, 'settings.language.en');

    await showTop(tester);
    expect(find.text('Settings'), findsOneWidget);
    expect((await stored.load()).language, AppLanguage.en);
    expect(scheduler.languages.last, AppLanguage.en);

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpApp(tester);
    await openSettings(tester);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('a refused reminder switches back off with a message', (
    tester,
  ) async {
    scheduler.permission = false;
    await pumpApp(tester);
    await openSettings(tester);

    await tapKey(tester, 'settings.reminder');

    expect(scheduler.requests, contains(true));
    expect(find.textContaining('Izinkan notifikasi Narai'), findsOneWidget);
    expect(find.byKey(const Key('settings.reminderTime')), findsNothing);
    expect((await stored.load()).reminderEnabled, isFalse);
  });

  testWidgets('an allowed reminder stays on and asks only once', (
    tester,
  ) async {
    await pumpApp(tester);
    await openSettings(tester);

    await tapKey(tester, 'settings.reminder');
    await tapKey(tester, 'settings.autoAdvance');

    expect(scheduler.requests, [true, false]);
    expect((await stored.load()).reminderEnabled, isTrue);
    await show(tester, 'settings.reminderTime');
    expect(find.text('08.00'), findsOneWidget);
  });

  testWidgets('unreadable settings offer a retry instead of defaults', (
    tester,
  ) async {
    final flaky = _FlakySettings(stored)..failLoad = true;
    await pumpApp(tester, settings: flaky);
    await openSettings(tester);
    expect(find.byKey(const Key('settings.theme.dark')), findsNothing);

    flaky.failLoad = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings.theme.dark')), findsOneWidget);
  });

  testWidgets('a change that cannot be saved is undone with a message', (
    tester,
  ) async {
    final flaky = _FlakySettings(stored)..failSave = true;
    await pumpApp(tester, settings: flaky);
    await openSettings(tester);

    await tapKey(tester, 'settings.theme.dark');

    expect(find.text('Pengaturan gagal disimpan.'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(const Key('settings.theme.dark'))),
      isSemantics(isChecked: false),
    );
  });

  testWidgets('the font samples fit side by side on a small phone', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);
    await openSettings(tester);

    Finder font(String name) => find.byKey(Key('settings.questionFont.$name'));
    expect(
      tester.getTopLeft(font('mincho')).dy,
      tester.getTopLeft(font('textbook')).dy,
    );
    final samples = find.text('きさ');
    expect(
      {for (var i = 0; i < 3; i++) tester.getSize(samples.at(i)).height},
      {58.0},
    );
    // "Buku teks" takes two lines there, without leaving a gap below.
    expect(
      tester.getBottomLeft(font('textbook')).dy -
          tester.getBottomLeft(find.text('Buku teks')).dy,
      lessThan(12),
    );
  });

  testWidgets('opens the problem report', (tester) async {
    await pumpApp(tester);
    await openSettings(tester);
    await show(tester, 'settings.reportProblem');
    await tester.tap(find.byKey(const Key('settings.reportProblem')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('report.description')), findsOneWidget);
  });

  testWidgets('a small phone with large text shows every setting', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await stored.save(const AppSettings(reminderEnabled: true));
    await pumpApp(tester);
    await openSettings(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();
    await show(tester, 'settings.about');
    expect(tester.takeException(), isNull);
  });
}

class _FlakySettings implements SettingsRepository {
  _FlakySettings(this.settings);

  final SettingsRepository settings;
  bool failLoad = false;
  bool failSave = false;

  @override
  Future<AppSettings> load() async =>
      failLoad ? throw StateError('unreadable') : settings.load();

  @override
  Future<void> save(AppSettings value) async =>
      failSave ? throw StateError('disk full') : settings.save(value);
}

class _FakeScheduler implements ReminderScheduler {
  bool permission = true;
  final List<bool> requests = [];
  final List<AppLanguage?> languages = [];

  @override
  Future<void> cancel() async {}

  @override
  Future<bool> ensurePermission({bool request = false}) async {
    requests.add(request);
    return permission;
  }

  @override
  Future<void> schedule(
    DateTime at, {
    required int dueCount,
    required bool daily,
    AppLanguage? language,
  }) async => languages.add(language);
}
