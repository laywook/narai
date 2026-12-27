import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/core/theme/theme.dart';
import 'package:narai/core/widgets/action_bar.dart';
import 'package:narai/core/widgets/answer_oval.dart';
import 'package:narai/core/widgets/confirm_delete.dart';
import 'package:narai/core/widgets/number_stepper.dart';
import 'package:narai/core/widgets/pen_mark.dart';
import 'package:narai/core/widgets/red_sheet.dart';

void main() {
  Widget app(Widget home) => MaterialApp(
    theme: naraiLightTheme(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('id'),
    home: home,
  );

  group('NumberStepper', () {
    late num value;
    late List<num> changes;

    Future<void> pump(
      WidgetTester tester, {
      num initial = 20,
      bool decimal = false,
    }) async {
      value = initial;
      changes = [];
      await tester.pumpWidget(
        app(
          Scaffold(
            body: Column(
              children: [
                StatefulBuilder(
                  builder: (context, setState) => NumberStepper(
                    label: 'Kartu',
                    value: value,
                    decimal: decimal,
                    onChanged: (changed) => setState(() {
                      changes.add(changed);
                      value = changed;
                    }),
                  ),
                ),
                const TextField(key: Key('other')),
              ],
            ),
          ),
        ),
      );
    }

    final field = find.descendant(
      of: find.byType(NumberStepper),
      matching: find.byType(TextField),
    );
    String shown(WidgetTester tester) =>
        tester.widget<TextField>(field).controller!.text;
    IconButton minus(WidgetTester tester) => tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.remove),
    );

    testWidgets('a typed number applies once, when the field is left', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(field, '150');
      expect(changes, isEmpty);
      await tester.tap(find.byKey(const Key('other')));
      await tester.pump();
      expect(changes, [150]);
    });

    for (final text in ['', '0']) {
      testWidgets('"$text" goes back to the last value', (tester) async {
        await pump(tester);
        await tester.enterText(field, text);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(shown(tester), '20');
        expect(changes, isEmpty);
      });
    }

    testWidgets('a typed number still applies when the screen is left', (
      tester,
    ) async {
      final changes = <num>[];
      await tester.pumpWidget(app(const SizedBox()));
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            body: NumberStepper(
              label: 'Kartu',
              value: 20,
              onChanged: changes.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(field, '30');
      navigator.pop();
      await tester.pumpAndSettle();
      expect(changes, [30]);
    });

    testWidgets('the buttons step from what is typed and stop above zero', (
      tester,
    ) async {
      await pump(tester, initial: 2);
      await tester.tap(find.byIcon(Icons.remove));
      await tester.pump();
      expect(changes, [1]);
      expect(minus(tester).onPressed, isNull);

      await tester.enterText(field, '7');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      expect(changes.last, 8);
      expect(shown(tester), '8');
    });

    testWidgets('decimals use the language\'s mark and accept either one', (
      tester,
    ) async {
      await pump(tester, initial: 1.5, decimal: true);
      expect(shown(tester), '1,5');
      for (final text in ['2,25', '2.75']) {
        await tester.enterText(field, text);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
      }
      expect(changes, [2.25, 2.75]);
    });

    testWidgets('screen readers hear the label on the field and both buttons', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);
      expect(
        tester.getSemantics(field),
        isSemantics(label: 'Kartu', value: '20', isTextField: true),
      );
      expect(find.byTooltip('Kurangi: Kartu'), findsOneWidget);
      expect(find.byTooltip('Tambah: Kartu'), findsOneWidget);
      semantics.dispose();
    });
  });

  testWidgets('an oval reads as a checkbox, a radio button or disabled', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Column(
            children: [
              OvalChoice(
                selected: true,
                onTap: () => taps++,
                child: const Text('kotak'),
              ),
              OvalChoice(
                selected: false,
                radio: true,
                onTap: () => taps++,
                child: const Text('radio'),
              ),
              const OvalChoice(
                selected: false,
                onTap: null,
                child: Text('mati'),
              ),
            ],
          ),
        ),
      ),
    );

    expect(
      tester.getSemantics(find.text('kotak')),
      isSemantics(
        label: 'kotak',
        isChecked: true,
        isInMutuallyExclusiveGroup: false,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('radio')),
      isSemantics(isChecked: false, isInMutuallyExclusiveGroup: true),
    );
    expect(
      tester.getSemantics(find.text('mati')),
      isSemantics(isEnabled: false, hasTapAction: false),
    );
    await tester.tap(find.text('kotak'));
    await tester.tap(find.text('radio'));
    expect(taps, 2);
    semantics.dispose();
  });

  for (final (size, scale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(844, 390), 1.0),
  ]) {
    testWidgets('the action bar reaches every edge at $size, ${scale}x text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(bottom: 34);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      var saved = 0;
      await tester.pumpWidget(
        app(
          Scaffold(
            bottomNavigationBar: ActionBar([
              const ActionBarItem(
                key: Key('first'),
                label: 'Tambah kata',
                onPressed: null,
              ),
              ActionBarItem(
                key: const Key('last'),
                label: 'Ulas',
                primary: true,
                onPressed: () => saved++,
                trailing: const Text('24 kartu'),
              ),
            ]),
          ),
        ),
      );

      final first = tester.getRect(find.byKey(const Key('first')));
      final last = tester.getRect(find.byKey(const Key('last')));
      expect(first.left, 0);
      expect(first.right, last.left);
      expect(last.right, size.width);
      expect(last.bottom, size.height);
      expect(first.height, last.height);
      expect(last.height, greaterThanOrEqualTo(88));
      // The label stays clear of the gesture bar.
      expect(
        tester.getRect(find.text('Ulas')).bottom,
        lessThanOrEqualTo(size.height - 34),
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('first')));
      await tester.tap(find.byKey(const Key('last')));
      expect(saved, 1);
    });
  }

  testWidgets('a long first action never breaks the main label', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      app(
        Scaffold(
          bottomNavigationBar: ActionBar([
            ActionBarItem(label: 'Simpan, tambah lagi', onPressed: () {}),
            ActionBarItem(label: 'Simpan', primary: true, onPressed: () {}),
          ]),
        ),
      ),
    );
    final label = tester.renderObject<RenderParagraph>(find.text('Simpan'));
    expect(
      label.size.width,
      greaterThanOrEqualTo(label.getMinIntrinsicWidth(0)),
    );
  });

  for (final (answer, deletes) in [('Batal', false), ('Hapus kata', true)]) {
    testWidgets('the red sheet deletes only on its button, not $answer', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(left: 40, top: 30);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final answers = <bool>[];
      await tester.pumpWidget(
        app(
          Scaffold(
            body: Column(
              children: [
                const TextField(),
                Builder(
                  builder: (context) => TextButton(
                    onPressed: () async => answers.add(
                      await confirmDelete(
                        context,
                        name: '猫',
                        body: 'Kartu dan riwayat ulasannya ikut dihapus.',
                        action: 'Hapus kata',
                      ),
                    ),
                    child: const Text('open'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus 猫?'), findsOneWidget);
      // It reaches past a cutout at the side, but stops below the status bar.
      final bar = tester.getRect(find.byType(ActionBar));
      expect((bar.left, bar.right, bar.bottom), (0, 360, 640));
      expect(
        tester.getRect(find.byType(RedSheet)).top,
        greaterThanOrEqualTo(30),
      );
      // The text scrolls at this size; the buttons stay on the screen.
      await tester.tap(find.text(answer).hitTestable());
      await tester.pumpAndSettle();
      expect(answers, [deletes]);

      // Leaving it any other way deletes nothing, and opens no keyboard.
      await tester.showKeyboard(find.byType(TextField));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(answers, [deletes, false]);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('pen marks appear at once when motion is reduced', (
    tester,
  ) async {
    for (final reduced in [false, true]) {
      await tester.pumpWidget(
        MediaQuery(
          key: UniqueKey(),
          data: MediaQueryData(disableAnimations: reduced),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: SizedBox(
                width: 44,
                height: 48,
                child: PenMark.wrong(animate: true, semanticLabel: 'Salah'),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.hasRunningAnimations, !reduced);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Salah'), findsOneWidget);
    }
  });
}
