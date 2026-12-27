import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/question_font.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/answer_oval.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/pen_mark.dart';
import '../../../core/widgets/red_sheet.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import '../domain/build_session.dart';
import '../domain/review.dart';
import '../domain/session.dart';
import 'review_text.dart';

/// Where this Card stands in its Round.
typedef RoundProgress = ({int number, List<bool> results, int pending});

/// One Card. Japanese sits above the prompt and the meaning below it; a red
/// sheet covers the Face being asked until the learner answers.
class QuestionView extends StatelessWidget {
  const QuestionView({
    super.key,
    required this.sessionCard,
    required this.review,
    required this.afterWrong,
    required this.questionFamily,
    required this.round,
    required this.correctCards,
    required this.dueTotal,
    required this.onSelect,
    required this.onReport,
    required this.onNext,
    required this.onClose,
  });

  final SessionCard sessionCard;
  final Review? review;
  final AfterWrong? afterWrong;
  final String? questionFamily;
  final RoundProgress round;
  final int correctCards;
  final int dueTotal;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onReport;

  /// Null while the review moves on by itself, which hides Next.
  final VoidCallback? onNext;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final gutters = PageBody.gutters(context);
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: gutters.left - 12,
            right: gutters.right,
          ),
          child: Row(
            children: [
              CloseReviewButton(onPressed: onClose),
              const SizedBox(width: 8),
              Expanded(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(
                    end: dueTotal == 0 ? 0.0 : correctCards / dueTotal,
                  ),
                  duration: motion(context, 150),
                  builder: (context, value, _) => LinearProgressIndicator(
                    key: const Key('review.progress'),
                    value: value,
                    minHeight: 4,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width / 2,
                ),
                child: Text(l10n.sessionProgress(correctCards, dueTotal)),
              ),
            ],
          ),
        ),
        Expanded(
          child: _Question(
            // Each presentation gets fresh options and scroll position; reused
            // ones would animate from the previous Card's answer.
            key: ObjectKey(sessionCard),
            view: this,
          ),
        ),
      ],
    );
  }
}

class CloseReviewButton extends StatelessWidget {
  const CloseReviewButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).closeReview,
    onPressed: onPressed,
    icon: Icon(Icons.close, color: Theme.of(context).colorScheme.onSurface),
  );
}

class _Question extends StatefulWidget {
  const _Question({super.key, required this.view});

  final QuestionView view;

  @override
  State<_Question> createState() => _QuestionState();
}

class _QuestionState extends State<_Question> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final view = widget.view;
      final l10n = AppLocalizations.of(context);
      final colors = context.semanticColors;
      final gutters = PageBody.gutters(context);
      final review = view.review;
      final answered = review != null;
      final faces = _Faces(view.sessionCard);
      final styles = _Styles(context, view.questionFamily);
      final layout = _QuestionLayout.of(
        context,
        box.biggest,
        view.sessionCard,
        faces,
        styles,
      );
      final entry = view.sessionCard.entry;
      final lower = faces.lower.isEmpty
          ? null
          : Text(
              faces.lower,
              style: styles
                  .lower(japanese: faces.lowerIsJapanese)
                  .copyWith(color: colors.pen),
            );
      // A correct answer that moves on by itself leaves no time to read one.
      final example = [
        if (!(answered && review.correct && view.onNext == null)) ...[
          if (entry.exampleJa.isNotEmpty)
            Text(entry.exampleJa, style: styles.example),
          if (entry.exampleTr.isNotEmpty)
            Text(entry.exampleTr, style: styles.translation),
        ],
      ];
      final lowerAfterOptions = layout.crowded && faces.askedAbove;
      final sheet = SizedBox.fromSize(
        size: layout.sheet,
        child: RedSheet(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(faces.question(l10n), style: styles.sheet),
            ),
          ),
        ),
      );

      return Stack(
        // The leaving sheet passes over the progress bar.
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            bottom: layout.bar,
            child: SingleChildScrollView(
              controller: _scroll,
              padding: gutters,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: layout.top),
                  _Slot(
                    height: layout.upper,
                    covered: !answered && faces.askedAbove,
                    sheet: sheet,
                    alignment: Alignment.bottomLeft,
                    child: answered && faces.upper.isNotEmpty
                        ? _Revealed(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                faces.upper,
                                textScaler: styles.bigScaler,
                                style: styles.upper.copyWith(color: colors.pen),
                              ),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: _slotGap),
                  SizedBox(
                    height: layout.prompt,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _Prompt(
                        view.sessionCard.prompt,
                        japanese: faces.promptIsJapanese,
                        style: styles
                            .prompt(japanese: faces.promptIsJapanese)
                            .copyWith(fontSize: layout.promptSize),
                      ),
                    ),
                  ),
                  const SizedBox(height: _slotGap),
                  _Slot(
                    height: layout.lower,
                    covered: !answered && !faces.askedAbove,
                    sheet: sheet,
                    alignment: Alignment.topLeft,
                    child: answered
                        ? _Explanation(
                            word: lowerAfterOptions ? null : lower,
                            example: layout.crowded ? const [] : example,
                          )
                        : null,
                  ),
                  for (final (index, option)
                      in view.sessionCard.options.indexed)
                    _Option(
                      key: Key('review.option.$index'),
                      number: index + 1,
                      label: option,
                      japanese: faces.answerIsJapanese,
                      style: layout.optionStyle,
                      textScaler: faces.answerIsJapanese
                          ? styles.bigScaler
                          : null,
                      height: layout.options[index],
                      answered: answered,
                      isAnswer: option == view.sessionCard.answer,
                      isChosen: option == review?.chosen,
                      onPressed: () => view.onSelect(option),
                      onReport: () => view.onReport(option),
                    ),
                  if (answered && layout.crowded)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: _Explanation(
                        word: lowerAfterOptions ? lower : null,
                        example: example,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (!answered)
            Positioned(
              left: gutters.left,
              right: gutters.right,
              bottom: 0,
              height: layout.bar,
              child: Align(
                alignment: Alignment.topCenter,
                child: _RoundFooter(view.round),
              ),
            )
          else ...[
            _FlyingSheet(
              from: Rect.fromLTWH(
                gutters.left - _sheetOverhang,
                (faces.askedAbove ? layout.top : layout.lowerTop) -
                    (_scroll.hasClients ? _scroll.offset : 0),
                layout.sheet.width,
                layout.sheet.height,
              ),
              page: box.biggest,
              bar: layout.bar,
              away: review.correct,
              label: Text(faces.question(l10n), style: styles.sheet),
            ),
            Positioned(
              key: const Key('review.bar'),
              left: 0,
              right: 0,
              bottom: 0,
              height: layout.bar,
              child: review.correct
                  ? _RightBar(styles: styles, onNext: view.onNext)
                  : _WrongBar(
                      answer: view.sessionCard.answer,
                      afterWrong: view.afterWrong,
                      styles: styles,
                      onNext: view.onNext,
                    ),
            ),
          ],
        ],
      );
    },
  );
}

const _slotGap = 6.0;
const _exampleGap = 6.0;
const _sheetOverhang = 8.0;

/// The option's oval and the gap after it.
const _optionIndent = 54.0;

/// Always kept free, so the flag that appears after the answer moves nothing.
const _flagWidth = 48.0;

/// Which Face goes where. A Japanese answer is asked above the prompt and a
/// Gloss below it; the third Face joins on the other side after the answer.
class _Faces {
  _Faces(SessionCard sessionCard)
    : _entry = sessionCard.entry,
      _prompt = sessionCard.card.promptFace,
      _answer = sessionCard.card.answerFace;

  final Entry _entry;
  final Face _prompt;
  final Face _answer;

  bool get askedAbove => answerIsJapanese;
  bool get promptIsJapanese => _prompt != Face.gloss;
  bool get answerIsJapanese => _answer != Face.gloss;
  bool get lowerIsJapanese => _lower != Face.gloss;
  String get upper => _text(askedAbove ? _answer : _third);
  String get lower => _text(_lower);

  Face get _lower => askedAbove ? _third : _answer;
  Face get _third =>
      Face.values.firstWhere((face) => face != _prompt && face != _answer);

  /// Empty for the Reading of a word that has none of its own.
  String _text(Face face) =>
      face == Face.reading && !_entry.hasReading ? '' : _entry.valueFor(face);

  String question(AppLocalizations l10n) => switch (_answer) {
    Face.gloss => l10n.answerPrompt,
    Face.reading => l10n.answerPromptReading,
    Face.kanji => l10n.answerPromptKanji,
  };
}

class _Styles {
  _Styles(BuildContext context, this._family)
    : _text = Theme.of(context).textTheme,
      _scheme = Theme.of(context).colorScheme,
      _onSheet = context.semanticColors.onSheet,
      scaler = MediaQuery.textScalerOf(context);

  final TextTheme _text;
  final ColorScheme _scheme;
  final Color _onSheet;
  final String? _family;
  final TextScaler scaler;

  /// Text that is large already grows less, to leave room for the rest.
  late final bigScaler = scaler.clamp(maxScaleFactor: 1.3);

  TextStyle get sheet => _text.titleMedium!.copyWith(color: _onSheet);
  TextStyle get upper => studyTextStyle(_family, size: 38, line: 48);
  TextStyle get example => studyTextStyle(_family, size: 18, line: 26);
  TextStyle get translation =>
      _text.bodyMedium!.copyWith(color: _scheme.onSurfaceVariant);
  TextStyle get verdict =>
      _text.headlineMedium!.copyWith(fontSize: 28, height: 34 / 28);
  TextStyle get next => _text.titleMedium!.copyWith(fontSize: 18);
  TextStyle get onSheet => _text.bodyMedium!.copyWith(color: _onSheet);

  TextStyle prompt({required bool japanese}) => japanese
      ? studyTextStyle(_family, size: 152, line: 160)
      : _text.headlineMedium!.copyWith(fontSize: 84, height: 1.15);
  TextStyle lower({required bool japanese}) => japanese
      ? studyTextStyle(_family, size: 25, line: 32)
      : _text.headlineSmall!;
  TextStyle option({required bool japanese}) => japanese
      ? studyTextStyle(_family, size: 32, line: 40)
      : _text.bodyLarge!.copyWith(fontSize: 23, height: 30 / 23);
}

/// Every measure of one Card's page. It depends only on the screen, the text
/// size and the Card, never on the answer, so answering moves nothing.
class _QuestionLayout {
  const _QuestionLayout({
    required this.top,
    required this.sheet,
    required this.upper,
    required this.prompt,
    required this.promptSize,
    required this.lower,
    required this.options,
    required this.optionStyle,
    required this.bar,
    required this.crowded,
  });

  factory _QuestionLayout.of(
    BuildContext context,
    Size page,
    SessionCard card,
    _Faces faces,
    _Styles styles,
  ) {
    final gutters = PageBody.gutters(context);
    final width = page.width - gutters.horizontal;
    final bar = _barHeight(context, width, styles);
    final room = page.height - bar;

    final label = measureText(
      context,
      faces.question(AppLocalizations.of(context)),
      styles.sheet,
      maxWidth: width + _sheetOverhang - 28,
    );
    final sheet = Size(
      max(min(318, width + _sheetOverhang), label.width + 28),
      max(50, label.height + 20),
    );
    final upper = max(sheet.height, styles.bigScaler.scale(48));

    double textHeight(String text, TextStyle style) => text.isEmpty
        ? 0
        : measureText(context, text, style, maxWidth: width).height;
    // When the meaning is asked, every option fits, so the space left for it
    // says nothing about which one is right.
    final lowerText = [
      for (final text in faces.askedAbove ? [faces.lower] : card.options)
        textHeight(text, styles.lower(japanese: faces.lowerIsJapanese)),
    ].reduce(max);
    final example =
        textHeight(card.entry.exampleJa, styles.example) +
        textHeight(card.entry.exampleTr, styles.translation);
    double lowerHeight(double text) =>
        max(faces.askedAbove ? 0.0 : sheet.height, text);

    final promptStyle = styles.prompt(japanese: faces.promptIsJapanese);
    double glossSize(double largest, double smallest, double height) =>
        _largestSize(
          context,
          card.prompt,
          promptStyle,
          largest: largest,
          smallest: smallest,
          box: Size(width, height),
        );
    final leastGloss = glossSize(
      styles.scaler.clamp(maxScaleFactor: 1.5).scale(24),
      24,
      double.infinity,
    );
    final leastPrompt = faces.promptIsJapanese
        ? 72.0
        : measureText(
            context,
            card.prompt,
            promptStyle.copyWith(fontSize: leastGloss),
            maxWidth: width,
            textScaler: TextScaler.noScaling,
          ).height;

    final optionStyle = styles.option(japanese: faces.answerIsJapanese);
    final optionWidth = width - _optionIndent - _flagWidth;
    late _QuestionLayout layout;
    // The prompt and the rows shrink first, then the options' text. If that is
    // not enough, the page scrolls.
    for (final (scale, crowded) in const [
      (1.0, false),
      (0.88, false),
      (0.76, false),
      (0.76, true),
    ]) {
      final style = optionStyle.copyWith(
        fontSize: optionStyle.fontSize! * scale,
      );
      final texts = [
        for (final option in card.options)
          faces.answerIsJapanese
              ? styles.bigScaler.scale(40 * scale)
              : measureText(
                  context,
                  option,
                  style,
                  maxWidth: optionWidth,
                ).height,
      ];
      final leastRows = [for (final text in texts) max(52.0, text + 12)];
      final mostRows = [for (final text in texts) max(76.0, text + 24)];
      final leastLower = lowerHeight(
        crowded
            ? (faces.askedAbove ? 0 : lowerText + 6)
            : lowerText + (example > 0 ? _exampleGap + example : 0) + 6,
      );
      final fixed = upper + 2 * _slotGap;
      final least = 8 + fixed + leastPrompt + leastLower + leastRows.sum;
      final mostPrompt = max(160.0, leastPrompt);
      final mostLower = max(crowded ? 0.0 : 102.0, leastLower);
      final most = 20 + fixed + mostPrompt + mostLower + mostRows.sum;
      final roomy = ((room - least) / (most - least)).clamp(0.0, 1.0);
      double between(double from, double to) => from + (to - from) * roomy;
      // Tall screens share what is left above the page and above the options.
      final spare = max(0.0, room - most) / 2;
      final prompt = between(leastPrompt, mostPrompt);

      layout = _QuestionLayout(
        top: between(8, 20) + spare,
        sheet: sheet,
        upper: upper,
        prompt: prompt,
        promptSize: faces.promptIsJapanese
            ? min(152, prompt * 0.95)
            : glossSize(84, leastGloss, prompt),
        lower: between(leastLower, mostLower) + spare,
        options: [
          for (final (index, row) in leastRows.indexed)
            between(row, mostRows[index]),
        ],
        optionStyle: style,
        bar: bar,
        crowded: crowded,
      );
      if (least <= room &&
          (scale < 0.8 ||
              faces.answerIsJapanese ||
              card.options.every(
                (option) =>
                    _keepsWords(context, option, style, optionWidth, null),
              ))) {
        break;
      }
    }
    return layout;
  }

  /// Fits the largest answer bar, so it is the same for every Card.
  static double _barHeight(BuildContext context, double width, _Styles styles) {
    final l10n = AppLocalizations.of(context);
    double height(String text, TextStyle style, double width) =>
        measureText(context, text, style, maxWidth: width).height;
    final verdict = measureText(
      context,
      l10n.wrongAnswer,
      styles.verdict,
      textScaler: styles.bigScaler,
    ).height;
    final note = usesLargeText(context)
        ? width
        : width - _NextLabel.widthOf(context, styles) - 16;
    final content =
        verdict +
        max(
          height(l10n.comesBack, styles.onSheet, note),
          height(l10n.cardPaused, styles.onSheet, note),
        );
    return max(104, 14 + content + _bottomPadding(context)).ceilToDouble();
  }

  final double top;
  final Size sheet;
  final double upper;
  final double prompt;
  final double promptSize;
  final double lower;
  final List<double> options;
  final TextStyle optionStyle;
  final double bar;

  /// The page scrolls, so what an answer adds goes after the options: kept
  /// free above them, its space would push them off the screen.
  final bool crowded;

  double get lowerTop => top + upper + prompt + 2 * _slotGap;
}

double _bottomPadding(BuildContext context) =>
    max(18, MediaQuery.paddingOf(context).bottom);

extension on List<double> {
  double get sum => fold(0, (total, value) => total + value);
}

/// Whether [text] wraps in [width] without splitting a word.
bool _keepsWords(
  BuildContext context,
  String text,
  TextStyle style,
  double width,
  TextScaler? textScaler,
) => text
    .split(' ')
    .every(
      (word) =>
          measureText(context, word, style, textScaler: textScaler).width <=
          width,
    );

/// The largest size at which [text] fits [box] without splitting a word.
double _largestSize(
  BuildContext context,
  String text,
  TextStyle style, {
  required double largest,
  required double smallest,
  required Size box,
}) {
  const unscaled = TextScaler.noScaling;
  for (var size = largest; size > smallest; size -= 2) {
    final sized = style.copyWith(fontSize: size);
    if (_keepsWords(context, text, sized, box.width, unscaled) &&
        measureText(
              context,
              text,
              sized,
              maxWidth: box.width,
              textScaler: unscaled,
            ).height <=
            box.height) {
      return size;
    }
  }
  return smallest;
}

/// The space above or below the prompt: covered by the red sheet, or showing
/// what belongs there.
class _Slot extends StatelessWidget {
  const _Slot({
    required this.height,
    required this.covered,
    required this.sheet,
    required this.alignment,
    required this.child,
  });

  final double height;

  /// Keeps the text next to the prompt.
  final Alignment alignment;
  final bool covered;
  final Widget sheet;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        if (child != null)
          Positioned.fill(
            child: Align(alignment: alignment, child: child),
          ),
        if (covered) Positioned(left: -_sheetOverhang, top: 0, child: sheet),
      ],
    ),
  );
}

/// Fades in once the sheet has started to move.
class _Revealed extends StatelessWidget {
  const _Revealed({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: motion(context, 320),
    curve: const Interval(100 / 320, 1),
    builder: (context, opacity, child) =>
        Opacity(opacity: opacity, child: child),
    child: child,
  );
}

/// What an answered Card adds: the third Face or the asked Gloss, then the
/// example sentence.
class _Explanation extends StatelessWidget {
  const _Explanation({required this.word, required this.example});

  final Widget? word;
  final List<Widget> example;

  @override
  Widget build(BuildContext context) => _Revealed(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ?word,
        if (word != null && example.isNotEmpty)
          const SizedBox(height: _exampleGap),
        ...example,
      ],
    ),
  );
}

class _Prompt extends StatelessWidget {
  const _Prompt(this.text, {required this.japanese, required this.style});

  final String text;
  final bool japanese;

  /// Its size already follows the device's text size.
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      key: const Key('review.prompt'),
      maxLines: japanese ? 1 : null,
      textScaler: TextScaler.noScaling,
      style: style,
    );
    return japanese
        ? FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: label,
          )
        : label;
  }
}

class _Option extends StatelessWidget {
  const _Option({
    super.key,
    required this.number,
    required this.label,
    required this.japanese,
    required this.style,
    required this.textScaler,
    required this.height,
    required this.answered,
    required this.isAnswer,
    required this.isChosen,
    required this.onPressed,
    required this.onReport,
  });

  final int number;
  final String label;
  final bool japanese;
  final TextStyle style;
  final TextScaler? textScaler;
  final double height;
  final bool answered;
  final bool isAnswer;
  final bool isChosen;
  final VoidCallback onPressed;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Text(
      label,
      maxLines: japanese ? 1 : null,
      textScaler: textScaler,
      style: style.copyWith(
        color: answered && !isAnswer
            ? scheme.onSurfaceVariant
            : scheme.onSurface,
      ),
    );
    return Semantics(
      container: true,
      button: true,
      enabled: !answered,
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, box) {
            final textRoom = box.maxWidth - _optionIndent - _flagWidth;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                InkWell(
                  onTap: answered ? null : onPressed,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: scheme.outlineVariant),
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: _optionIndent,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: ExcludeSemantics(
                              child: AnswerOval(
                                filled: isChosen,
                                label: '$number',
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: japanese
                              ? FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: text,
                                )
                              : text,
                        ),
                        SizedBox(
                          width: _flagWidth,
                          child: answered && !isAnswer
                              ? IconButton(
                                  tooltip: l10n.reportDecoy,
                                  onPressed: onReport,
                                  icon: Icon(
                                    Icons.flag_outlined,
                                    size: 20,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                if (answered && isAnswer)
                  Positioned(
                    left: 27,
                    top: -6,
                    height: height + 12,
                    width: min(
                      measureText(
                            context,
                            label,
                            style,
                            maxWidth: japanese ? double.infinity : textRoom,
                            textScaler: textScaler,
                          ).width +
                          70,
                      box.maxWidth - 27,
                    ),
                    child: IgnorePointer(
                      child: PenMark.right(
                        animate: true,
                        semanticLabel: l10n.correct,
                      ),
                    ),
                  ),
                if (isChosen && !isAnswer)
                  Positioned(
                    left: -14,
                    top: (height - 60) / 2,
                    width: 58,
                    height: 60,
                    child: IgnorePointer(
                      child: PenMark.wrong(
                        animate: true,
                        semanticLabel: l10n.wrongAnswer,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The Round's number and one mark for each of its Cards.
class _RoundFooter extends StatelessWidget {
  const _RoundFooter(this.round);

  final RoundProgress round;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final quiet = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final position = round.results.length + 1;
    final total = position + round.pending;
    Widget oval(Color color, double width) => Container(
      width: 14,
      height: 22,
      decoration: ShapeDecoration(
        shape: OvalBorder(
          side: BorderSide(color: color, width: width),
        ),
      ),
    );

    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(
        children: [
          Text(l10n.roundRecap(round.number), style: quiet),
          const SizedBox(width: 16),
          Expanded(
            child: Semantics(
              label: l10n.roundPosition(
                position,
                total,
                round.results.where((correct) => correct).length,
              ),
              excludeSemantics: true,
              child: LayoutBuilder(
                builder: (context, box) => Align(
                  alignment: Alignment.centerRight,
                  heightFactor: 1,
                  // Long Rounds have more marks than fit on one line.
                  child:
                      round.results.length * 32 + (round.pending + 1) * 24 >
                          box.maxWidth + 10
                      ? Text('$position / $total', style: quiet)
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 10,
                          children: [
                            for (final correct in round.results)
                              SizedBox.square(
                                dimension: correct ? 22 : 20,
                                child: correct
                                    ? const PenMark.right(strokeWidth: 2.6)
                                    : const PenMark.wrong(strokeWidth: 2.8),
                              ),
                            oval(scheme.onSurface, 2),
                            for (var i = 0; i < round.pending; i++)
                              oval(scheme.outline, 1.5),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The sheet once the learner has answered: a right answer slides it [away],
/// a wrong one drops it onto the bar.
class _FlyingSheet extends StatelessWidget {
  const _FlyingSheet({
    required this.from,
    required this.page,
    required this.bar,
    required this.away,
    required this.label,
  });

  final Rect from;
  final Size page;
  final double bar;
  final bool away;
  final Widget label;

  @override
  Widget build(BuildContext context) {
    final to = away
        ? Rect.fromLTWH(page.width + 40, from.top - 30, from.width, from.height)
        : Rect.fromLTWH(-30, page.height - bar, page.width + 60, bar + 48);
    // Wide screens tilt it less, so its edge stays within the bar.
    final degrees = away ? 7.0 : -min(2.0, 900 / to.width);
    return Positioned.fill(
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: motion(context, 340),
            curve: const Cubic(0.3, 0.75, 0.2, 1),
            builder: (context, t, child) => Stack(
              clipBehavior: Clip.none,
              children: [
                if (!away || t < 1)
                  Positioned.fromRect(
                    rect: Rect.lerp(from, to, t)!,
                    child: RedSheet(
                      degrees: -1.4 + (degrees + 1.4) * t,
                      child: Opacity(
                        opacity: away ? 1 : max(0, 1 - 2 * t),
                        child: child,
                      ),
                    ),
                  ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Align(alignment: Alignment.centerLeft, child: label),
            ),
          ),
        ),
      ),
    );
  }
}

class _NextLabel extends StatelessWidget {
  const _NextLabel(this.styles, {required this.color, this.spread = false});

  final _Styles styles;
  final Color color;

  /// Moves the arrow to the far end.
  final bool spread;

  static const _arrow = 22.0;

  static double widthOf(BuildContext context, _Styles styles) =>
      measureText(
        context,
        AppLocalizations.of(context).next,
        styles.next,
        textScaler: styles.bigScaler,
      ).width +
      12 +
      _arrow;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: spread ? MainAxisSize.max : MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    spacing: 12,
    children: [
      Text(
        AppLocalizations.of(context).next,
        textScaler: styles.bigScaler,
        style: styles.next.copyWith(color: color),
      ),
      Icon(Icons.arrow_forward, size: _arrow, color: color),
    ],
  );
}

/// "Benar" and Next. The whole bar goes on to the next Card.
class _RightBar extends StatelessWidget {
  const _RightBar({required this.styles, required this.onNext});

  final _Styles styles;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final gutters = PageBody.gutters(context);
    final bottom = _bottomPadding(context);
    return ClipRect(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 0),
        duration: motion(context, 240),
        curve: Curves.easeOut,
        builder: (context, offset, child) =>
            FractionalTranslation(translation: Offset(0, offset), child: child),
        child: Material(
          color: scheme.surface,
          shape: Border(top: BorderSide(color: scheme.outlineVariant)),
          child: InkWell(
            onTap: onNext,
            excludeFromSemantics: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(gutters.left, 0, 12, bottom),
                    child: Semantics(
                      container: true,
                      liveRegion: true,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          AppLocalizations.of(context).correct,
                          textScaler: styles.bigScaler,
                          style: styles.verdict,
                        ),
                      ),
                    ),
                  ),
                ),
                if (onNext != null)
                  SizedBox(
                    width: max(
                      210,
                      24 + _NextLabel.widthOf(context, styles) + gutters.right,
                    ),
                    child: Semantics(
                      container: true,
                      button: true,
                      onTap: onNext,
                      child: Ink(
                        color: scheme.primary,
                        padding: EdgeInsets.fromLTRB(
                          24,
                          0,
                          gutters.right,
                          bottom,
                        ),
                        child: _NextLabel(
                          styles,
                          color: scheme.onPrimary,
                          spread: true,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What the dropped sheet says. The whole bar goes on to the next Card.
class _WrongBar extends StatelessWidget {
  const _WrongBar({
    required this.answer,
    required this.afterWrong,
    required this.styles,
    required this.onNext,
  });

  final String answer;
  final AfterWrong? afterWrong;
  final _Styles styles;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final gutters = PageBody.gutters(context);
    final color = context.semanticColors.onSheet;
    final note = switch (afterWrong) {
      AfterWrong.returns => l10n.comesBack,
      AfterWrong.suspended => l10n.cardPaused,
      AfterWrong.neither || null => null,
    };
    // Read out as one message, apart from the Next button.
    final verdict = Semantics(
      container: true,
      liveRegion: true,
      label: [l10n.incorrect(answer), ?note].join('. '),
      excludeSemantics: true,
      child: Text(
        l10n.wrongAnswer,
        textScaler: styles.bigScaler,
        style: styles.verdict.copyWith(color: color),
      ),
    );
    final noteText = note == null
        ? null
        : ExcludeSemantics(child: Text(note, style: styles.onSheet));
    final next = Semantics(
      container: true,
      button: true,
      onTap: onNext,
      child: _NextLabel(styles, color: color),
    );
    final large = usesLargeText(context);

    return _Revealed(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onNext,
          excludeFromSemantics: true,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              gutters.left,
              14,
              gutters.right,
              _bottomPadding(context),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  spacing: 16,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [verdict, if (!large) ?noteText],
                      ),
                    ),
                    next,
                  ],
                ),
                if (large) ?noteText,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
