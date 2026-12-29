import 'dart:io';
import 'dart:math';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Card;
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/core/theme/theme.dart';
import 'package:narai/core/widgets/pen_mark.dart';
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

  testWidgets('one to three kanji share one size and four fit the width', (
    tester,
  ) async {
    screen(tester, const Size(390, 844));
    final rects = <Rect>[];
    for (final kanji in ['木', '友達', '図書館', '地下鉄駅']) {
      await pump(tester, _card(Face.kanji, Face.gloss, kanji: kanji));
      rects.add(tester.getRect(find.byKey(const Key('review.prompt'))));
    }
    final [one, two, three, four] = rects;
    expect(two.height, one.height);
    expect(three.height, one.height);
    expect(four.right, lessThanOrEqualTo(390 - 24));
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

  SessionCard longCard(
    Face answer,
    String word,
    List<String> decoys,
  ) => SessionCard(
    card: Card(id: 1, entryId: 1, promptFace: Face.kanji, answerFace: answer),
    entry: Entry(
      id: 1,
      kanji: '結構',
      reading: answer == Face.reading ? word : 'けっこう',
      gloss: answer == Face.gloss ? word : 'cukup; bagus',
      glossLanguage: GlossLanguage.id,
      exampleJa: 'いいえ、もう結構です。',
      exampleTr: 'Tidak, terima kasih, sudah cukup.',
    ),
    decoySet: DecoySet(id: 1, entryId: 1, answerFace: answer, decoys: decoys),
    random: Random(1),
  );

  testWidgets('four answers share one size, set by the longest', (
    tester,
  ) async {
    screen(tester, const Size(390, 844));
    // The size of the painted text, after any shrinking to fit.
    Set<double> heights(SessionCard card) => {
      for (final option in card.options)
        tester.getRect(find.text(option)).height,
    };
    Set<double?> sizes(SessionCard card) => {
      for (final option in card.options)
        tester.widget<Text>(find.text(option)).style!.fontSize,
    };

    final readings = longCard(Face.reading, 'いっしょうけんめい', [
      'けんめい',
      'いっしょけんめい',
      'いっしょう',
    ]);
    await pump(tester, readings);
    expect(heights(readings), hasLength(1));
    expect(sizes(readings).single, closeTo(240 / 9, 0.1));

    for (final (word, decoys, size) in [
      ('cukup', ['kurang', 'penting', 'sibuk'], 23.0),
      (
        'menggantung; memakai kacamata',
        ['melepas', 'membuka', 'memotong'],
        19.0,
      ),
      (
        'cukup; bagus; tidak usah (menolak dengan halus)',
        ['kurang', 'penting', 'sibuk'],
        19.0,
      ),
    ]) {
      final card = longCard(Face.gloss, word, decoys);
      await tester.pumpWidget(const SizedBox());
      await pump(tester, card);
      expect(sizes(card), {size}, reason: word);
      for (var i = 0; i < 4; i++) {
        final row = find.byKey(Key('review.option.$i'));
        expect(tester.getSize(row).height, 68, reason: '$word $i');
      }
    }
  });

  testWidgets('a long meaning and its example fit above the answers', (
    tester,
  ) async {
    screen(tester, const Size(390, 844));
    const gloss = 'cukup; bagus; tidak usah (menolak dengan halus)';
    const example = 'いいえ、もう結構です。';
    const translation = 'Tidak, terima kasih, sudah cukup.';
    final card = longCard(Face.gloss, gloss, ['kurang', 'penting', 'sibuk']);
    await pump(tester, card, chosen: 'kurang');
    await tester.pumpAndSettle();

    final meaning = tester.getRect(find.text(gloss).first);
    final options = top(tester, reviewOption(card.options.first));
    expect(meaning.bottom, lessThan(top(tester, find.text(example))));
    expect(
      tester.getRect(find.text(translation)).bottom,
      lessThanOrEqualTo(options),
    );
    // They step down together, within the space every Card keeps for them.
    expect(tester.widget<Text>(find.text(gloss).first).style!.fontSize, 19);
    expect(
      tester.getRect(find.text(translation)).bottom - meaning.top,
      lessThanOrEqualTo(130),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the text under the prompt gives way step by step', (
    tester,
  ) async {
    screen(tester, const Size(390, 844));
    SessionCard card(String gloss, String example) => SessionCard(
      card: const Card(
        id: 1,
        entryId: 1,
        promptFace: Face.kanji,
        answerFace: Face.reading,
      ),
      entry: Entry(
        id: 1,
        kanji: '会社',
        reading: 'かいしゃ',
        gloss: gloss,
        glossLanguage: GlossLanguage.id,
        exampleJa: example,
        exampleTr: _exampleTr,
      ),
      decoySet: const DecoySet(
        id: 1,
        entryId: 1,
        answerFace: Face.reading,
        decoys: ['かいしや', 'がいしゃ', 'かしゃ'],
      ),
      random: Random(1),
    );
    double? size(String text) =>
        tester.widget<Text>(find.text(text)).style!.fontSize;

    // A Japanese sentence may break anywhere, so two lines are enough for it.
    const sentence = '父は毎朝七時に家を出て、電車で会社に行きます。';
    await pump(tester, card('kantor', sentence), chosen: 'かいしゃ');
    await tester.pumpAndSettle();
    expect([size('kantor'), size(sentence), size(_exampleTr)], [25, 17, 15]);

    // The translation goes last, when a typed Gloss leaves it no room.
    final gloss = List.filled(12, 'perusahaan besar').join('; ');
    await tester.pumpWidget(const SizedBox());
    await pump(tester, card(gloss, sentence), chosen: 'かいしゃ');
    await tester.pumpAndSettle();
    expect(find.text(sentence), findsOneWidget);
    expect(find.text(_exampleTr), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a pair stays on one line, or breaks at its hyphen', (
    tester,
  ) async {
    screen(tester, const Size(390, 844));
    final card = longCard(Face.gloss, 'tidak ada apa-apa, berbondong-bondong', [
      'kurang',
      'penting',
      'sibuk',
    ]);
    for (final (text, kept) in [
      (1.0, 'tidak ada apa-\u2060apa, berbondong-\u2060bondong'),
      // Too wide at this size: without the hyphen it would split anywhere.
      (2.0, 'tidak ada apa-\u2060apa, berbondong-bondong'),
    ]) {
      screen(tester, const Size(390, 844), text: text);
      await pump(tester, card);
      expect(find.text(kept), findsOneWidget, reason: '$text');
    }
  });

  testWidgets('a long card on a small phone loses nothing', (tester) async {
    screen(tester, const Size(360, 560));
    final card = longCard(
      Face.gloss,
      'cukup; bagus; tidak usah (menolak dengan halus); lumayan juga',
      ['kurang', 'penting', 'sibuk'],
    );
    await pump(tester, card, chosen: 'kurang');
    await tester.pumpAndSettle();
    final translation = find.text('Tidak, terima kasih, sudah cukup.');
    await tester.ensureVisible(translation);
    await tester.pumpAndSettle();
    expect(translation.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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

  testWidgets('the circle on the last option stays clear of the bar', (
    tester,
  ) async {
    for (final size in const [Size(360, 740), Size(412, 915)]) {
      screen(tester, size);
      for (final answer in [Face.reading, Face.gloss]) {
        final card = _card(Face.kanji, answer);
        card.options
          ..remove(card.answer)
          ..add(card.answer);
        for (final chosen in [card.answer, card.options.first]) {
          await tester.pumpWidget(const SizedBox());
          await pump(tester, card, chosen: chosen);
          await tester.pumpAndSettle();
          final circle = tester.getRect(
            find.descendant(
              of: find.byKey(const Key('review.option.3')),
              matching: find.byType(PenMark),
            ),
          );
          var top = tester.getRect(find.byKey(const Key('review.bar'))).top;
          if (chosen != card.answer) {
            // The painted sheet is tilted, so its right corner is the highest.
            final sheet = find.descendant(
              of: find.byType(RedSheet),
              matching: find.byType(DecoratedBox),
            );
            top = min(top, tester.getTopRight(sheet).dy);
          }
          // The stroke dips just out of its box.
          expect(circle.bottom + 2, lessThan(top), reason: '$size $chosen');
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
