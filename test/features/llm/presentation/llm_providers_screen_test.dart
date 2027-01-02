import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/features/decoy/data/decoy_repository.dart';
import 'package:narai/features/llm/data/llm_repository.dart';
import 'package:narai/features/llm/domain/llm.dart';
import 'package:narai/features/llm/domain/repositories.dart';
import 'package:narai/features/llm/presentation/llm_providers_screen.dart';

import '../../../support/seed.dart';

class _FakeKeys implements LlmKeyStore {
  final Map<int, String> values = {};
  final List<int> deleted = [];
  bool failToDelete = false;

  @override
  Future<String?> read(int providerId) async => values[providerId];

  @override
  Future<void> write(int providerId, String apiKey) async {
    values[providerId] = apiKey;
  }

  @override
  Future<void> delete(int providerId) async {
    if (failToDelete) throw StateError('keystore');
    deleted.add(providerId);
    values.remove(providerId);
  }
}

class _FakeTester implements LlmConnectionTester {
  final List<LlmProvider> tested = [];
  final List<String> keys = [];

  @override
  Future<LlmResponse> test(LlmProvider provider, String apiKey) async {
    tested.add(provider);
    keys.add(apiKey);
    return const LlmResponse(text: 'OK', model: 'test-model');
  }
}

void main() {
  late AppDatabase db;
  late DriftLlmRepository repository;
  late _FakeKeys keys;
  late _FakeTester connection;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftLlmRepository(db);
    keys = _FakeKeys();
    connection = _FakeTester();
  });

  tearDown(() => db.close());

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          llmRepositoryProvider.overrideWithValue(repository),
          llmKeyStoreProvider.overrideWithValue(keys),
          llmConnectionTesterProvider.overrideWithValue(connection),
          decoyRepositoryProvider.overrideWithValue(DriftDecoyRepository(db)),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: const [Locale('id'), Locale('en')],
          home: const LlmProvidersScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openDelete(WidgetTester tester) async {
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    final delete = find.byKey(const Key('llm.delete'));
    await tester.scrollUntilVisible(
      delete,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(delete);
    await tester.pumpAndSettle();
  }

  testWidgets('providers are numbered in the order they are tried', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final (label, priority, enabled) in [
      ('Third', 5, true),
      ('First', 0, true),
      ('Unused', 0, false),
      ('Second', 0, true),
    ]) {
      await repository.saveProvider(
        LlmProvider(
          type: LlmProviderType.deepseek,
          label: label,
          priority: priority,
          enabled: enabled,
          aiConsented: true,
        ),
      );
    }
    tester.view
      ..physicalSize = const Size(400, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpScreen(tester);

    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(
      [
        for (final name in ['First', 'Unused', 'Second', 'Third']) top(name),
      ],
      orderedEquals(
        [
          for (final name in ['First', 'Unused', 'Second', 'Third']) top(name),
        ]..sort(),
      ),
    );
    for (final (number, name) in [(1, 'First'), (2, 'Second'), (3, 'Third')]) {
      final oval = find.bySemanticsLabel(RegExp('^Number $number'));
      expect(tester.getTopLeft(oval).dy, closeTo(top(name), 30));
    }
    expect(find.bySemanticsLabel(RegExp('^Number 4')), findsNothing);
    expect(find.text('Disabled, so not used'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a provider whose key cannot be deleted is kept', (tester) async {
    await repository.saveProvider(
      const LlmProvider(type: LlmProviderType.deepseek, label: 'Kept'),
    );
    keys.failToDelete = true;
    await pumpScreen(tester);

    await openDelete(tester);
    await tester.tap(find.byKey(const Key('sheet.confirm')));
    await tester.pumpAndSettle();

    expect(await repository.providers(), hasLength(1));
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byKey(const Key('llm.delete')), findsOneWidget);
  });

  testWidgets('adds, tests and deletes a provider', (tester) async {
    await pumpScreen(tester);

    expect(
      find.text('No providers yet. Add one to generate meaning decoys.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('llm.add')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('llm.label')), 'My DeepSeek');
    await tester.enterText(find.byKey(const Key('llm.key')), 'sk-secret');
    await tester.scrollUntilVisible(
      find.byKey(const Key('llm.test')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('llm.test')));
    await tester.pumpAndSettle();

    expect(find.text('Allow AI?'), findsOneWidget);
    expect(find.textContaining('My DeepSeek'), findsWidgets);
    await tester.tap(find.text('Agree'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Connection OK: OK'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Connection OK: OK'), findsOneWidget);
    expect(keys.values.containsValue('sk-secret'), isFalse);
    expect(connection.tested.single.label, 'My DeepSeek');

    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();

    expect(find.text('My DeepSeek'), findsOneWidget);
    final stored = (await repository.providers()).single;
    expect(stored.label, 'My DeepSeek');
    expect(stored.type, LlmProviderType.deepseek);
    expect(stored.aiConsented, isTrue);
    expect(keys.values[stored.id], 'sk-secret');
    expect(await db.select(db.llmProviders).get(), hasLength(1));
    final rows = await db.customSelect('SELECT * FROM llm_providers').get();
    expect(
      rows
          .expand((row) => row.data.values)
          .map((value) => '$value')
          .any((value) => value.contains('sk-secret')),
      isFalse,
    );

    await openDelete(tester);
    expect(find.text('Delete My DeepSeek?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sheet.confirm')));
    await tester.pumpAndSettle();

    expect(await repository.providers(), isEmpty);
    expect(keys.deleted, [stored.id]);
  });

  testWidgets('edits a label without exposing the saved key', (tester) async {
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.anthropic,
        label: 'Old label',
        defaultModel: 'claude-3-5-haiku-latest',
        aiConsented: true,
      ),
    );
    keys.values[saved.id!] = 'sk-stored';
    await pumpScreen(tester);

    expect(find.text('A key is saved. Leave blank to keep it.'), findsNothing);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(
      find.text('A key is saved. Leave blank to keep it.'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('llm.label')), 'New label');
    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();

    expect(find.text('New label'), findsOneWidget);
    expect(keys.values[saved.id], 'sk-stored');
    final stored = (await repository.providers()).single;
    expect(stored.label, 'New label');
    expect(stored.aiConsented, isTrue);
  });

  testWidgets('saving a provider clears waiting upgrades, leaving does not', (
    tester,
  ) async {
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.deepseek,
        label: 'Mine',
        aiConsented: true,
      ),
    );
    keys.values[saved.id!] = 'sk-stored';
    await seedReviewableEntry(db);
    await db
        .into(db.generationJobs)
        .insert(
          GenerationJobsCompanion.insert(
            entryId: 1,
            faces: 'gloss',
            attempts: const Value(13),
            status: const Value('failed'),
            nextRetryAt: Value(DateTime.now().add(const Duration(days: 3))),
          ),
        );
    Future<GenerationJobRow> job() => db.select(db.generationJobs).getSingle();
    await pumpScreen(tester);

    Future<void> openForm() async {
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
    }

    await openForm();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect((await job()).nextRetryAt, isNotNull);

    await openForm();
    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();
    expect((await job()).nextRetryAt, isNull);
    expect((await job()).attempts, 0);
  });

  testWidgets('changing a provider type resets consent and asks again', (
    tester,
  ) async {
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.anthropic,
        label: 'Old label',
        defaultModel: 'claude-3-5-haiku-latest',
        aiConsented: true,
      ),
    );
    keys.values[saved.id!] = 'sk-stored';
    await pumpScreen(tester);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('llm.type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OpenAI').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();

    expect(find.text('Allow AI?'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    final stored = (await repository.providers()).single;
    expect(stored.type, LlmProviderType.openai);
    expect(stored.aiConsented, isFalse);
    expect(keys.values[saved.id], 'sk-stored');
  });

  testWidgets('changing a custom endpoint resets consent and asks again', (
    tester,
  ) async {
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.custom,
        label: 'Custom',
        baseUrl: 'https://old.example/v1',
        defaultModel: 'model',
        aiConsented: true,
      ),
    );
    keys.values[saved.id!] = 'sk-stored';
    await pumpScreen(tester);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('llm.baseUrl')),
      'https://new.example/v1',
    );
    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();

    expect(find.text('Allow AI?'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    final stored = (await repository.providers()).single;
    expect(stored.baseUrl, 'https://new.example/v1');
    expect(stored.aiConsented, isFalse);
    expect(keys.values[saved.id], 'sk-stored');
  });

  testWidgets('a custom provider needs HTTPS outside private networks', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tester.tap(find.byKey(const Key('llm.add')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('llm.costCap')), findsOneWidget);
    await tester.tap(find.byKey(const Key('llm.type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom (OpenAI-compatible)').last);
    await tester.pumpAndSettle();

    // The price is unknown, so a dollar cap could never trigger.
    expect(find.byKey(const Key('llm.costCap')), findsNothing);
    expect(find.byKey(const Key('llm.tokenCap')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('llm.model')), 'model');
    await tester.enterText(
      find.byKey(const Key('llm.baseUrl')),
      'http://llm.example/v1',
    );
    await tester.enterText(find.byKey(const Key('llm.key')), 'sk-secret');
    await tester.scrollUntilVisible(
      find.byKey(const Key('llm.test')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('llm.test')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Use an https:// address'), findsOneWidget);
    expect(connection.tested, isEmpty);

    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();
    expect(await repository.providers(), isEmpty);

    await tester.scrollUntilVisible(
      find.byKey(const Key('llm.baseUrl')),
      -100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('llm.baseUrl')),
      'http://192.168.1.5:11434/v1',
    );
    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agree'));
    await tester.pumpAndSettle();
    expect(
      (await repository.providers()).single.baseUrl,
      'http://192.168.1.5:11434/v1',
    );
    expect(find.text('0 tokens today'), findsOneWidget);
    expect(find.textContaining(r'$'), findsNothing);
  });

  testWidgets('testing a provider after an endpoint change asks again', (
    tester,
  ) async {
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.anthropic,
        label: 'Consented',
        defaultModel: 'claude-3-5-haiku-latest',
        aiConsented: true,
      ),
    );
    keys.values[saved.id!] = 'sk-stored';
    await pumpScreen(tester);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('llm.type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OpenAI').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('llm.test')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('llm.test')));
    await tester.pumpAndSettle();

    expect(find.text('Allow AI?'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(connection.tested, isEmpty);
  });

  testWidgets('declining the consent notice saves the provider unconsented', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('llm.add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('llm.label')), 'No AI');
    await tester.enterText(find.byKey(const Key('llm.key')), 'sk-secret');
    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    expect((await repository.providers()).single.aiConsented, isFalse);
    expect(find.text('Not allowed yet, so not used'), findsOneWidget);
  });

  testWidgets('revokes AI consent from the list', (tester) async {
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.deepseek,
        label: 'Consented',
        aiConsented: true,
      ),
    );
    keys.values[saved.id!] = 'sk-stored';
    await pumpScreen(tester);

    await tester.tap(find.text('Revoke consent'));
    await tester.pumpAndSettle();

    expect((await repository.providers()).single.aiConsented, isFalse);
    expect(find.text('AI consent revoked.'), findsOneWidget);
    expect(find.text('Not allowed yet, so not used'), findsOneWidget);
  });

  testWidgets('reopening the screen shows usage recorded meanwhile', (
    tester,
  ) async {
    final provider = await repository.saveProvider(
      const LlmProvider(type: LlmProviderType.deepseek, label: 'DeepSeek'),
    );
    await pumpScreen(tester);
    expect(find.textContaining('130 tokens'), findsNothing);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const SizedBox()),
    );
    await tester.pumpAndSettle();
    await repository.recordUsage(
      providerId: provider.id!,
      task: LlmTask.decoys,
      usage: const LlmTokenUsage(input: 100, output: 30),
      at: DateTime.now(),
    );
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LlmProvidersScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('130 tokens'), findsOneWidget);
  });

  const noDollarCap =
      "This model's price is unknown, so there is no dollar cap. "
      'Use the token cap.';
  const uncheckedCap =
      'The dollar cap cannot be checked for this model. '
      'Set a daily token cap.';

  testWidgets('a dollar cap is offered only for the default model', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(400, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpScreen(tester);
    await tester.tap(find.byKey(const Key('llm.add')));
    await tester.pumpAndSettle();

    final costCap = find.byKey(const Key('llm.costCap'));
    final model = find.byKey(const Key('llm.model'));
    await tester.enterText(costCap, '1');
    await tester.enterText(model, 'deepseek-pro');
    await tester.pumpAndSettle();
    expect(costCap, findsNothing);
    expect(find.text(noDollarCap), findsOneWidget);

    await tester.enterText(model, '');
    await tester.pumpAndSettle();
    expect(costCap, findsOneWidget);
    expect(find.text(noDollarCap), findsNothing);

    await tester.enterText(model, 'deepseek-pro');
    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();

    final stored = (await repository.providers()).single;
    expect(stored.defaultModel, 'deepseek-pro');
    expect(stored.dailyCostCap, isNull);
  });

  for (final (name, model, routeModel) in [
    ('another model', 'deepseek-pro', null),
    ('a route to another model', null, 'deepseek-pro'),
  ]) {
    testWidgets('a saved dollar cap with $name warns and shows tokens only', (
      tester,
    ) async {
      final saved = await repository.saveProvider(
        LlmProvider(
          type: LlmProviderType.deepseek,
          label: 'Capped',
          defaultModel: model,
          dailyCostCap: 1,
        ),
      );
      if (routeModel != null) {
        await repository.saveRoute(
          LlmRoute(
            task: LlmTask.decoys,
            providerId: saved.id!,
            model: routeModel,
          ),
        );
      }
      await repository.recordUsage(
        providerId: saved.id!,
        task: LlmTask.decoys,
        usage: const LlmTokenUsage(input: 100, output: 30),
        at: DateTime.now(),
      );

      await pumpScreen(tester);

      expect(find.text(uncheckedCap), findsOneWidget);
      expect(find.text('130 tokens today'), findsOneWidget);
      expect((await repository.providers()).single.dailyCostCap, 1);
    });
  }

  testWidgets('the form says that saving removes an unchecked dollar cap', (
    tester,
  ) async {
    await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.deepseek,
        label: 'Capped',
        defaultModel: 'deepseek-pro',
        dailyCostCap: 1,
      ),
    );
    await pumpScreen(tester);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(
      find.text('Saving removes the dollar cap. Set a daily token cap.'),
      findsOneWidget,
    );
  });

  testWidgets('shows today usage, estimated spend and a reached cap', (
    tester,
  ) async {
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.deepseek,
        label: 'Capped',
        dailyTokenCap: 10,
      ),
    );
    await repository.recordUsage(
      providerId: saved.id!,
      task: LlmTask.decoys,
      usage: const LlmTokenUsage(input: 100, cached: 20, output: 30),
      at: DateTime.now(),
    );

    await pumpScreen(tester);

    expect(find.text(r'130 tokens today, under $0.01'), findsOneWidget);
    expect(find.text('Decoys 130'), findsOneWidget);
    expect(
      find.text('Daily cap reached. AI requests can resume tomorrow.'),
      findsOneWidget,
    );
  });
}
