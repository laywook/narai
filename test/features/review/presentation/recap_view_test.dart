import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Card;
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/core/theme/theme.dart';
import 'package:narai/core/widgets/pen_mark.dart';
import 'package:narai/features/deck/domain/gloss_language.dart';
import 'package:narai/features/decoy/domain/decoy_set.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/domain/build_session.dart';
import 'package:narai/features/review/domain/grade.dart';
import 'package:narai/features/review/domain/review.dart';
import 'package:narai/features/review/domain/session.dart';
import 'package:narai/features/review/presentation/recap_view.dart';

SessionAnswer _answer(
  Face prompt,
  Face answer, {
  String kanji = '友達',
  String reading = 'ともだち',
  String gloss = 'teman',
  String? chosen,
  Grade? grade,
}) {
  final card = SessionCard(
    card: Card(id: 1, entryId: 1, promptFace: prompt, answerFace: answer),
    entry: Entry(
      id: 1,
      kanji: kanji,
      reading: reading,
      gloss: gloss,
      glossLanguage: GlossLanguage.id,
    ),
    decoySet: DecoySet(
      id: 1,
      entryId: 1,
      answerFace: answer,
      decoys: const ['a', 'b', 'c'],
    ),
    random: Random(1),
  );
  return SessionAnswer(
    card: card,
    review: Review(
      cardId: 1,
      grade: grade ?? (chosen == null ? Grade.good : Grade.again),
      responseMs: 1000,
      chosen: chosen ?? card.answer,
      correct: chosen == null,
      guessed: false,
      reviewedAt: DateTime(2026),
    ),
  );
}

void main() {
  Future<void> pump(
    WidgetTester tester,
    List<SessionAnswer> answers, {
    double text = 1,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: naraiLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: Scaffold(
          body: RecapView(
            recap: RoundRecap(
              roundNo: 1,
              answers: answers,
              remaining: 3,
              last: false,
              limitReached: false,
            ),
            questionFamily: null,
            onFinish: () {},
          ),
        ),
      ),
    );
  }

  double? size(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.fontSize;

  testWidgets('the Grade stands under its mark', (tester) async {
    await pump(tester, [
      _answer(Face.kanji, Face.reading),
      _answer(Face.kanji, Face.reading, chosen: 'ともたち'),
    ]);
    // Wrong answers come first.
    for (final (grade, mark) in [('Ulangi', 'Salah'), ('Baik', 'Benar')]) {
      final label = tester.getRect(find.text(grade));
      final pen = tester.getRect(
        find.byWidgetPredicate(
          (widget) => widget is PenMark && widget.semanticLabel == mark,
        ),
      );
      expect(label.top, greaterThanOrEqualTo(pen.bottom), reason: grade);
      expect(label.center.dx, closeTo(pen.center.dx, 0.5), reason: grade);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('each Grade has a colour of its own', (tester) async {
    await pump(tester, [
      for (final grade in Grade.values)
        _answer(Face.kanji, Face.reading, grade: grade),
    ]);
    final colors = {
      for (final label in ['Ulangi', 'Sulit', 'Baik', 'Mudah'])
        tester
            .widget<ColoredBox>(
              find
                  .ancestor(
                    of: find.text(label),
                    matching: find.byType(ColoredBox),
                  )
                  .first,
            )
            .color,
    };
    expect(colors, hasLength(Grade.values.length));
  });

  testWidgets('short meanings stay large and long ones step down', (
    tester,
  ) async {
    const long = 'cukup; bagus; tidak usah';
    await pump(tester, [
      _answer(Face.gloss, Face.reading, gloss: 'guru'),
      _answer(Face.gloss, Face.reading, gloss: long),
    ]);
    expect(size(tester, 'guru'), 21);
    expect(size(tester, long), lessThan(17));

    await pump(tester, [
      _answer(Face.kanji, Face.gloss, gloss: 'guru'),
      _answer(Face.kanji, Face.gloss, gloss: long, chosen: 'sakit'),
    ]);
    expect(size(tester, 'guru'), 17);
    expect(size(tester, long), lessThan(17));
    expect(size(tester, 'sakit'), 15);
  });

  testWidgets('a long Japanese prompt takes two lines', (tester) async {
    await pump(tester, [
      _answer(Face.kanji, Face.gloss, kanji: 'コミュニケーション', reading: ''),
    ]);
    // No line starts with ー.
    expect(find.text('コミュニ\nケーション'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('コミュニケーション')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text puts the answer below its prompt', (tester) async {
    await pump(tester, [
      _answer(Face.kanji, Face.reading, chosen: 'ともたち'),
    ], text: 2);
    expect(
      tester.getRect(find.text('ともだち')).top,
      greaterThanOrEqualTo(tester.getRect(find.text('友達')).bottom),
    );
    // Its colour hugs the Grade instead of filling the row.
    final tag = find.ancestor(
      of: find.text('Ulangi'),
      matching: find.byType(ColoredBox),
    );
    expect(
      tester.getSize(tag.first).width,
      tester.getSize(find.text('Ulangi')).width + 10,
    );
    expect(tester.takeException(), isNull);
  });
}
