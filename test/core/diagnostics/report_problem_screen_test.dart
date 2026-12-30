import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/diagnostics/crash_reporting.dart';
import 'package:narai/core/diagnostics/report_problem_screen.dart';
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/core/theme/theme.dart';
import 'package:narai/core/widgets/load_error.dart';
import 'package:narai/features/llm/domain/llm.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

const _description = Key('report.description');
const _details = Key('report.details');

void main() {
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'Narai',
      packageName: 'com.laywook.narai',
      version: '9.8.7',
      buildNumber: '65',
      buildSignature: '',
    ),
  );

  Future<void> pump(WidgetTester tester, Widget home, {double text = 1}) =>
      tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          theme: naraiLightTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(text)),
            child: child!,
          ),
          home: home,
        ),
      );

  String details(WidgetTester tester) =>
      tester.widget<TextField>(find.byKey(_details)).controller!.text;

  group('the email', () {
    test('keeps every character of the report', () {
      final email = reportEmail(
        description: 'Saves 猫 & "kucing" + 100%?',
        details: 'line one\nline two',
      );

      expect(email.scheme, 'mailto');
      expect(email.path, 'support@laywook.com');
      expect(email.query, isNot(contains('+')));
      expect(email.queryParameters, {
        'subject': 'Narai problem report',
        'body': 'Saves 猫 & "kucing" + 100%?\r\n\r\nline one\r\nline two',
      });
    });

    test('marks where long details were cut', () {
      final body = reportEmail(
        description: 'Stuck',
        details: 'top${'x' * 9000}bottom',
      ).queryParameters['body']!;

      expect(body, startsWith('Stuck\r\n\r\ntopxxx'));
      expect(body, endsWith('x\r\n[...]'));
      expect(body.length, lessThan(4100));
    });
  });

  test('an AI provider error is described without its text', () {
    final described = describeError(
      LlmFailure(LlmFailureKind.values.first, 'bad key sk-secret'),
      StackTrace.fromString('#0 main'),
    );

    expect(described, contains(LlmFailureKind.values.first.name));
    expect(described, contains('#0 main'));
    expect(described, isNot(contains('sk-secret')));
  });

  testWidgets('sends the description and the details as edited', (
    tester,
  ) async {
    final launched = <Uri>[];
    await pump(
      tester,
      ReportProblemScreen(
        launch: (url) async {
          launched.add(url);
          return true;
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(details(tester), startsWith('Narai 9.8.7 (65)\n'));

    // Nothing to report yet.
    await tester.tap(find.byKey(const Key('report.send')));
    await tester.pumpAndSettle();
    expect(launched, isEmpty);

    await tester.enterText(find.byKey(_description), 'The download is stuck');
    await tester.enterText(find.byKey(_details), 'only this');
    await tester.pump();
    await tester.tap(find.byKey(const Key('report.send')));
    await tester.pumpAndSettle();

    expect(
      launched.single.queryParameters['body'],
      'The download is stuck\r\n\r\nonly this',
    );
    expect(find.byType(SnackBar), findsNothing);
  });

  for (final (name, launch) in <(String, Future<bool> Function(Uri))>[
    ('refuses', (_) async => false),
    ('throws', (_) async => throw PlatformException(code: 'none')),
  ]) {
    testWidgets('says so when opening an email app $name', (tester) async {
      await pump(
        tester,
        ReportProblemScreen(error: StateError('broken'), launch: launch),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('report.send')));
      await tester.pumpAndSettle();

      expect(
        find.text('Could not open an email app. Copy the report instead.'),
        findsOneWidget,
      );
    });
  }

  testWidgets('copies the whole report, however long', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pump(
      tester,
      ReportProblemScreen(error: StateError('${'x' * 9000}end')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('report.copy')));
    await tester.pumpAndSettle();

    expect(copied, endsWith('xend'));
    expect(find.text('Report copied.'), findsOneWidget);
  });

  testWidgets('a failing page is reported once and opens the form', (
    tester,
  ) async {
    final events = <SentryEvent>[];
    await tester.runAsync(
      () => Sentry.init((options) {
        options
          ..dsn = 'https://key@example.invalid/1'
          ..beforeSend = (event, hint) {
            events.add(scrubCrashEvent(event, hint)!);
            return null;
          };
      }),
    );
    addTearDown(Sentry.close);

    // Riverpod shows the error only after 38 seconds of its own retries.
    var attempts = 0;
    final failing = FutureProvider<int>((ref) async {
      attempts++;
      // A new error each time: Sentry drops one it has already seen.
      throw FormatException('bad value kucing $attempts');
    });
    await pump(
      tester,
      ProviderScope(
        child: Consumer(
          builder: (context, ref, _) => Scaffold(
            body: ref
                .watch(failing)
                .when(
                  loading: () => const CircularProgressIndicator(),
                  data: (_) => const SizedBox(),
                  error: (error, stackTrace) => LoadError(
                    error: error,
                    stackTrace: stackTrace,
                    onRetry: () => ref.invalidate(failing),
                  ),
                ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    // Sentry's own work alternates between real and fake time.
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }

    expect(attempts, greaterThan(1));
    expect(events, hasLength(1));
    expect(events.single.exceptions!.single.type, 'FormatException');
    expect(events.single.exceptions!.single.value, isNull);

    await tester.tap(find.byKey(const Key('loadError.report')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(details(tester), contains('bad value kucing'));
  });

  for (final size in const [Size(320, 568), Size(640, 320)]) {
    testWidgets('fits a $size screen with large text', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pump(
        tester,
        Scaffold(
          body: LoadError(
            error: StateError('broken'),
            stackTrace: null,
            onRetry: () {},
          ),
        ),
        text: 2,
      );
      await tester.ensureVisible(find.byKey(const Key('loadError.report')));
      await tester.tap(find.byKey(const Key('loadError.report')));
      await tester.pumpAndSettle();

      expect(find.byType(ReportProblemScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
