import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/pen_mark.dart';
import '../domain/grade.dart';
import '../domain/session.dart';
import 'finish_view.dart';
import 'review_text.dart';

/// A finished Round: its score in red pen and every answer, wrong ones first.
class RecapView extends StatelessWidget {
  const RecapView({
    super.key,
    required this.recap,
    required this.questionFamily,
    required this.onFinish,
  });

  final RoundRecap recap;
  final String? questionFamily;

  /// Ends the session before its Cards run out.
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final gutters = PageBody.gutters(context);
    final answers = [
      // Wrong answers first: they are what is worth rereading.
      ...recap.answers.where((answer) => !answer.review.correct),
      ...recap.answers.where((answer) => answer.review.correct),
    ];

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (recap.last)
          const SizedBox(height: 48)
        else
          TextButton(
            onPressed: onFinish,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              textStyle: theme.textTheme.bodyLarge?.copyWith(
                fontSize: 16,
                decoration: TextDecoration.underline,
              ),
            ),
            child: Text(l10n.finishReview),
          ),
        const SizedBox(height: 12),
        Semantics(
          header: true,
          child: Text(
            l10n.roundRecap(recap.roundNo),
            style: theme.textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          [
            l10n.averageResponse(secondsText(context, recap.averageMs)),
            if (!recap.last)
              l10n.remainingCards(recap.remaining)
            else if (recap.limitReached)
              l10n.reviewDailyLimit
            else
              l10n.allCardsDone,
          ].join('\n'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    final score = _Score(correct: recap.correct, size: recap.size);

    return ListView(
      padding: gutters.copyWith(bottom: 24),
      children: [
        if (usesLargeText(context)) ...[
          heading,
          const SizedBox(height: 12),
          Align(alignment: Alignment.centerLeft, child: score),
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: heading),
              Padding(padding: const EdgeInsets.only(top: 18), child: score),
            ],
          ),
        const SizedBox(height: 20),
        for (final (index, answer) in answers.indexed)
          _AnswerRow(
            answer: answer,
            questionFamily: questionFamily,
            first: index == 0,
          ),
        if (recap.last && recap.roundNo == 1) ...[
          const SizedBox(height: 24),
          const SessionSeal(size: 104),
        ],
      ],
    );
  }
}

/// "7/8", written and underlined twice by the teacher's pen.
class _Score extends StatelessWidget {
  const _Score({required this.correct, required this.size});

  final int correct;
  final int size;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    image: true,
    label: AppLocalizations.of(context).roundScore(correct, size),
    excludeSemantics: true,
    child: Transform.rotate(
      angle: -0.105,
      child: SizedBox(
        width: 142,
        child: Column(
          children: [
            SizedBox(
              height: 92,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$correct/$size',
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    // Bundled with digits and the slash only.
                    fontFamily: 'KleeOneScore',
                    fontSize: 84,
                    height: 92 / 84,
                    letterSpacing: -2,
                    color: context.semanticColors.pen,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22, child: PenMark.underline()),
          ],
        ),
      ),
    ),
  );
}

class _AnswerRow extends StatelessWidget {
  const _AnswerRow({
    required this.answer,
    required this.questionFamily,
    required this.first,
  });

  final SessionAnswer answer;
  final String? questionFamily;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = context.semanticColors;
    final pen = colors.pen;
    final correct = answer.review.correct;
    final card = answer.card.card;
    final prompt = FaceText(
      answer.card.prompt,
      face: card.promptFace,
      family: questionFamily,
      size: 29,
      shortGlossSize: 21,
      glossSizes: const [16, 14, 13],
    );
    final result = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FaceText(
          answer.card.answer,
          face: card.answerFace,
          family: questionFamily,
          size: 19,
          shortGlossSize: 17,
          glossSizes: const [16, 14, 13],
          color: pen,
        ),
        if (!correct)
          Semantics(
            label: '${l10n.yourChoice}: ${answer.review.chosen}',
            excludeSemantics: true,
            child: FaceText(
              answer.review.chosen,
              face: card.answerFace,
              family: questionFamily,
              size: 16,
              glossSizes: const [15, 14, 13],
              color: scheme.onSurfaceVariant,
              struck: true,
            ),
          ),
      ],
    );
    final (gradeLabel, gradeColor) = switch (answer.review.grade) {
      Grade.again => (l10n.gradeAgain, pen),
      Grade.hard => (l10n.gradeHard, colors.gradeHard),
      Grade.good => (l10n.gradeGood, colors.gradeGood),
      Grade.easy => (l10n.gradeEasy, colors.gradeEasy),
    };
    final grade = Container(
      color: gradeColor,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      child: Text(
        gradeLabel,
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: scheme.surface,
        ),
      ),
    );
    final mark = SizedBox.square(
      dimension: 26,
      child: correct
          ? PenMark.right(strokeWidth: 3, semanticLabel: l10n.correct)
          : PenMark.wrong(strokeWidth: 3.2, semanticLabel: l10n.wrongAnswer),
    );

    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 66),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          border: Border(
            top: first
                ? BorderSide(color: scheme.onSurface, width: 2)
                : BorderSide(color: scheme.outlineVariant),
          ),
        ),
        child: usesLargeText(context)
            ? Row(
                spacing: 14,
                children: [
                  mark,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [prompt, result, grade],
                    ),
                  ),
                ],
              )
            : Row(
                spacing: 10,
                children: [
                  SizedBox(
                    width: MediaQuery.textScalerOf(context).scale(52),
                    child: Column(spacing: 3, children: [mark, grade]),
                  ),
                  SizedBox(width: 118, child: prompt),
                  Expanded(child: result),
                ],
              ),
      ),
    );
  }
}
