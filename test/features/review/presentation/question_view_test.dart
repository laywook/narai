import 'dart:io';
import 'dart:math';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Card;
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/core/theme/theme.dart';
import 'package:narai/core/widgets/red_sheet.dart';
import 'package:narai/features/deck/domain/gloss_language.dart';
import 'package:narai/features/decoy/domain/decoy_set.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/domain/build_session.dart';
import 'package:narai/features/review/domain/grade.dart';
import 'package:narai/features/review/domain/review.dart';
import 'package:narai/features/review/domain/session.dart';
import 'package:narai/features/review/presentation/question_view.dart';

import '../../../support/review.dart';

const _exampleJa = '友達と駅で会います。';
const _exampleTr = 'Bertemu teman di stasiun.';

SessionCard _card(
  Face prompt,
  Face answer, {
  String kanji = '友達',
  String reading = 'ともだち',
  bool example = true,
}) => SessionCard(
  card: Card(id: 1, entryId: 1, promptFace: prompt, answerFace: answer),
  entry: Entry(
    id: 1,
    kanji: kanji,
    reading: reading,
    gloss: 'teman',
    glossLanguage: GlossLanguage.id,
    exampleJa: example ? _exampleJa : '',
    exampleTr: example ? _exampleTr : '',
  ),
  decoySet: DecoySet(
    id: 1,
    entryId: 1,
    answerFace: answer,
    decoys: switch (answer) {
      Face.gloss => const ['keluarga', 'tetangga', 'guru'],
      Face.reading => const ['ともたち', 'ともだし', 'どもだち'],
      Face.kanji => const ['友人', '有達', '友建'],
    },
  ),
  random: Random(1),
);

void main() {
  setUpAll(() async {
    // The test font's square letters wrap far sooner than the app's own.
    final loader = FontLoader(uiFontFamily);
    for (final weight in ['Medium', 'Bold']) {
      loader.addFont(
        File('assets/fonts/ZenKakuGothicNew-$weight-Latin.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    }
    await loader.load();
  });

  /// Shows [card], answered with [chosen] when given.
  Future<void> pump(
    WidgetTester tester,
    SessionCard card, {
    String? chosen,
    AfterWrong? afterWrong,
    bool autoNext = false,
    bool reducedMotion = false,
    List<bool> results = const [],
    int pending = 0,
    VoidCallback? onNext,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: naraiLightTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('id'),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
        child: child!,
      ),
      home: Scaffold(
        body: QuestionView(
          sessionCard: card,
          review: chosen == null
              ? null
              : Review(
                  cardId: 1,
                  grade: chosen == card.answer ? Grade.good : Grade.again,
                  responseMs: 1000,
                  chosen: chosen,
                  correct: chosen == card.answer,
                  guessed: false,
                  reviewedAt: DateTime(2026),
                ),
          afterWrong: afterWrong,
          questionFamily: null,
          round: (number: 1, results: results, pending: pending),
          correctCards: 0,
          dueTotal: 4,
          onSelect: (_) {},
          onReport: (_) {},
          onNext: autoNext ? null : onNext ?? () {},
          onClose: () {},
        ),
      ),
    ),
  );

  void screen(WidgetTester tester, Size size, {double text = 1}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  double top(WidgetTester tester, Finder finder) => tester.getRect(finder).top;

  testWidgets('Japanese is asked above the prompt and the meaning below', (
    tester,
  ) async {
    screen(tester, const Size(390, 844));
    // Asked Face, then the Face that joins on the other side.
    for (final (prompt, answer, above, below) in [
      (Face.kanji, Face.reading, 'ともだち', 'teman'),
      (Face.gloss, Face.reading, 'ともだち', '友達'),
      (Face.gloss, Face.kanji, '友達', 'ともだち'),
      (Face.reading, Face.gloss, '友達', 'teman'),
      (Face.kanji, Face.gloss, 'ともだち', 'teman'),
    ]) {
      final card = _card(prompt, answer);
      final reason = '$prompt to $answer';
      await tester.pumpWidget(const SizedBox());
      await pump(tester, card);
      final asked = top(tester, find.byKey(const Key('review.prompt')));
      final sheet = top(tester, find.byType(RedSheet));
      expect(sheet < asked, answer != Face.gloss, reason: reason);
      // Nothing but the options gives the answer away.
      expect(find.text(card.answer), findsOneWidget, reason: reason);

      await pump(tester, card, chosen: card.answer);
      await tester.pumpAndSettle();
      expect(top(tester, find.text(above).first), lessThan(asked));
      final shown = top(tester, find.text(below).first);
      expect(shown, greaterThan(asked), reason: reason);
      expect(shown, lessThan(top(tester, reviewOption(card.options.first))));
    }
  });

  testWidgets('a word without a Reading of its own leaves its place empty', (
    tester,
  ) async {
    final card = _card(Face.kanji, Face.gloss, kanji: 'たくさん', reading: '');
    await pump(tester, card, chosen: card.answer);
    await tester.pumpAndSettle();
    expect(find.text('たくさん'), findsOneWidget);
    expect(find.text(''), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the example shows only after the answer', (tester) async {
    final card = _card(Face.kanji, Face.reading);
    final wrong = card.options.firstWhere((option) => option != card.answer);
    for (final (chosen, autoNext, shown) in [
      (null, false, false),
      (card.answer, false, true),
      (wrong, false, true),
      // Too little time to read it before the next Card.
      (card.answer, true, false),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await pump(tester, card, chosen: chosen, autoNext: autoNext);
      await tester.pumpAndSettle();
      final matcher = shown ? findsOneWidget : findsNothing;
      expect(find.text(_exampleJa), matcher, reason: '$chosen $autoNext');
      expect(find.text(_exampleTr), matcher, reason: '$chosen $autoNext');
    }
  });

  testWidgets('a wrong answer says what happens to the Card', (tester) async {
    final card = _card(Face.kanji, Face.reading);
    const returns = 'Muncul lagi di akhir ronde';
    const paused = 'Kartu ini dijeda sampai katanya diedit';
    for (final (after, note) in [
      (AfterWrong.returns, returns),
      (AfterWrong.suspended, paused),
      (AfterWrong.neither, null),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await pump(tester, card, chosen: 'ともたち', afterWrong: after);
      await tester.pumpAndSettle();
      expect(find.text('Salah'), findsOneWidget);
      for (final text in [returns, paused]) {
        expect(find.text(text), text == note ? findsOneWidget : findsNothing);
      }
      // Read out in one go, and apart from the Next button.
      final verdict = ['Salah. Jawaban yang benar: ともだち', ?note].join('. ');
      expect(find.semantics.byLabel(verdict), findsOne);
      expect(find.semantics.byLabel('Berikutnya'), findsOne);
    }
  });

  testWidgets('the whole answer bar goes on to the next Card', (tester) async {
    final card = _card(Face.kanji, Face.reading);
    for (final (chosen, verdict) in [
      (card.answer, 'Benar'),
      ('ともたち', 'Salah'),
    ]) {
      var moved = 0;
      await tester.pumpWidget(const SizedBox());
      await pump(tester, card, chosen: chosen, onNext: () => moved++);
      await tester.pumpAndSettle();
      await tester.tap(find.text(verdict));
      await tester.tap(find.text('Berikutnya'));
      expect(moved, 2, reason: verdict);
      // Screen readers get one Next: close, Next and three reports.
      expect(
        find.semantics.byAction(SemanticsAction.tap),
        findsExactly(5),
        reason: verdict,
      );
    }
  });

  for (final (size, text, visible) in [
    (const Size(400, 844), 1.0, 4),
    (const Size(360, 640), 1.0, 4),
    (const Size(360, 560), 1.0, 4),
    // Too little room: the page scrolls, with the options in view first.
    (const Size(360, 640), 2.0, 2),
    (const Size(844, 390), 1.0, 1),
  ]) {
    testWidgets('answering moves nothing at $size and ${text}x', (
      tester,
    ) async {
      screen(tester, size, text: text);
      for (final answer in [Face.reading, Face.gloss]) {
        final card = _card(Face.kanji, answer);
        await tester.pumpWidget(const SizedBox());
        await pump(tester, card);
        Map<String, Rect> geometry() => {
          'prompt': tester.getRect(find.byKey(const Key('review.prompt'))),
          for (final option in card.options)
            option: tester.getRect(reviewOption(option)),
        };
        final before = geometry();
        for (final option in card.options.take(visible)) {
          expect(reviewOption(option).hitTestable(), findsOneWidget);
        }

        await pump(
          tester,
          card,
          chosen: card.options.firstWhere((option) => option != card.answer),
          afterWrong: AfterWrong.suspended,
        );
        await tester.pumpAndSettle();
        expect(geometry(), before);
        expect(find.text('Berikutnya').hitTestable(), findsOneWidget);
        await tester.ensureVisible(find.text(_exampleTr));
        await tester.pumpAndSettle();
        expect(find.text(_exampleTr).hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('the sheet slides away or lands on the bar', (tester) async {
    const size = Size(390, 844);
    screen(tester, size);
    final card = _card(Face.kanji, Face.reading);
    for (final reducedMotion in [false, true]) {
      for (final correct in [true, false]) {
        await tester.pumpWidget(const SizedBox());
        await pump(tester, card, reducedMotion: reducedMotion);
        final from = tester.getCenter(find.byType(RedSheet));
        await pump(
          tester,
          card,
          chosen: correct ? card.answer : 'ともたち',
          reducedMotion: reducedMotion,
        );
        if (!reducedMotion) {
          expect(tester.getCenter(find.byType(RedSheet)), from);
          await tester.pumpAndSettle();
        }
        if (correct) {
          expect(find.byType(RedSheet), findsNothing);
        } else {
          final sheet = tester.getRect(find.byType(RedSheet));
          final bar = tester.getRect(find.byKey(const Key('review.bar')));
          expect(sheet.top, bar.top);
          expect(sheet.left, lessThan(0));
          expect(sheet.right, greaterThan(size.width));
        }
      }
    }
  });

  testWidgets('the Round shows its marks, or its position when it is long', (
    tester,
  ) async {
    screen(tester, const Size(390, 844));
    final card = _card(Face.kanji, Face.reading);
    await pump(tester, card, results: [true, false], pending: 4);
    expect(
      find.bySemanticsLabel('Kartu ke-3 dari 7 di ronde ini, 1 benar'),
      findsOneWidget,
    );
    expect(find.text('3 / 7'), findsNothing);
    expect(tester.takeException(), isNull);

    await pump(tester, card, results: [true, false], pending: 27);
    expect(find.text('3 / 30'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
