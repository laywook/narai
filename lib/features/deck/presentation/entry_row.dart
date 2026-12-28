import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/question_font.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/measure_text.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/red_sheet.dart';
import '../../note/domain/entry.dart';
import 'answer_sheet.dart';

/// One word of a Deck. The word opens Edit, and the answer beside it slides
/// the [sheet]. Without a sheet the whole row opens Edit.
class EntryRow extends StatelessWidget {
  const EntryRow({
    super.key,
    required this.entry,
    required this.questionFamily,
    required this.sheet,
    required this.onEdit,
  });

  final Entry entry;
  final String? questionFamily;
  final AnswerSheet? sheet;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final gutters = PageBody.gutters(context);
    // Clear of the sheet when it is slid away.
    final right = max(
      gutters.right,
      AnswerSheetHeader.edgeInSight(context) + 12,
    );
    // Large text puts the answer below the word instead of beside it.
    final stacked = usesLargeText(context);
    final text = stacked || entry.kanji.length < 6
        ? entry.kanji
        : breakWord(entry.kanji);
    final size = stacked ? 40.0 : _wordSize(text);

    Widget word = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        text,
        // A line break of the layout's is not part of the word.
        semanticsLabel: entry.kanji,
        style: studyTextStyle(questionFamily, size: size, line: size * 1.2),
      ),
    );
    Widget answer = _Answer(
      entry: entry,
      questionFamily: questionFamily,
      padding: EdgeInsets.only(
        left: stacked ? gutters.left : 12,
        top: stacked ? 4 : 13,
        right: right,
        bottom: 13,
      ),
      maxWidth:
          MediaQuery.sizeOf(context).width -
          gutters.left -
          (stacked ? 0 : AnswerSheetHeader.wordWidth + 12) -
          right,
      // A search result shows why it matches.
      maxLines: stacked || sheet == null ? null : 4,
    );
    if (sheet case final sheet?) {
      word = _Word(word: entry.kanji, onTap: onEdit, child: word);
      answer = _Covered(entry: entry, sheet: sheet, child: answer);
    }

    final row = stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(padding: gutters.copyWith(top: 14), child: word),
              answer,
            ],
          )
        : Stack(
            children: [
              // First, so that it is read out before its answer.
              Positioned(
                left: gutters.left,
                top: 0,
                bottom: 0,
                width: 126,
                child: word,
              ),
              Padding(
                padding: EdgeInsets.only(
                  left: gutters.left + AnswerSheetHeader.wordWidth,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 79),
                  child: answer,
                ),
              ),
            ],
          );
    return sheet == null
        ? Semantics(
            container: true,
            button: true,
            child: InkWell(onTap: onEdit, child: row),
          )
        : row;
  }

  /// The size at which the longest line of [word] fits the 124 left of the
  /// sheet.
  static double _wordSize(String word) {
    final lines = word.split('\n');
    final longest = lines.map((line) => line.length).reduce(max);
    return min(
      lines.length > 1 ? 30 : 40,
      (124 / max(1, longest)).floorToDouble(),
    );
  }
}

/// The word, dimmed while it is pressed.
class _Word extends StatefulWidget {
  const _Word({required this.word, required this.onTap, required this.child});

  final String word;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Word> createState() => _WordState();
}

class _WordState extends State<_Word> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    excludeSemantics: true,
    label: AppLocalizations.of(context).editEntryOf(widget.word),
    onTap: widget.onTap,
    child: InkWell(
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      onTap: widget.onTap,
      onHighlightChanged: (pressed) => setState(() => _pressed = pressed),
      child: Opacity(opacity: _pressed ? 0.55 : 1, child: widget.child),
    ),
  );
}

class _Answer extends StatelessWidget {
  const _Answer({
    required this.entry,
    required this.questionFamily,
    required this.padding,
    required this.maxWidth,
    required this.maxLines,
  });

  final Entry entry;
  final String? questionFamily;
  final EdgeInsets padding;
  final double maxWidth;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final pen = context.semanticColors.pen;
    final style = Theme.of(context).textTheme.bodyLarge!;
    final (gloss, size) = wholeWords(
      context,
      entry.gloss,
      style,
      sizes: const [17, 15, 14, 13],
      maxWidth: maxWidth,
    );
    return Padding(
      padding: padding,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (entry.hasReading)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                entry.reading,
                style: studyTextStyle(
                  questionFamily,
                  size: 18,
                  line: 25,
                  color: pen,
                ),
              ),
            ),
          Text(
            gloss,
            semanticsLabel: entry.gloss,
            maxLines: maxLines,
            overflow: maxLines == null ? null : TextOverflow.ellipsis,
            style: style.copyWith(fontSize: size, height: 1.35, color: pen),
          ),
        ],
      ),
    );
  }
}

/// An answer under the [sheet]. A slide or a tap there moves the sheet.
class _Covered extends StatelessWidget {
  const _Covered({
    required this.entry,
    required this.sheet,
    required this.child,
  });

  final Entry entry;
  final AnswerSheet sheet;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void toggle() => sheet.toggle(entry.id);
    return ListenableBuilder(
      listenable: sheet,
      builder: (context, child) => Semantics(
        container: true,
        button: true,
        excludeSemantics: true,
        onTap: toggle,
        label: sheet.covers(entry.id)
            ? l10n.showAnswer(entry.kanji)
            : [
                if (entry.hasReading) entry.reading,
                entry.gloss,
                l10n.hideAnswer(entry.kanji),
              ].join('. '),
        child: child,
      ),
      child: SheetSlider(
        sheet: sheet,
        entry: entry.id,
        child: InkWell(
          key: Key('entry.answer.${entry.id}'),
          onTap: toggle,
          child: usesLargeText(context)
              ? Stack(
                  children: [
                    child,
                    Positioned.fill(
                      left: PageBody.gutters(context).left - 4,
                      bottom: 9,
                      child: _Strip(entry: entry.id, sheet: sheet),
                    ),
                  ],
                )
              : child,
        ),
      ),
    );
  }
}

/// Large text puts words between the answers, where one sheet would cover them
/// too. So each answer has a strip that moves as the [sheet] would.
class _Strip extends StatelessWidget {
  const _Strip({required this.entry, required this.sheet});

  final int entry;
  final AnswerSheet sheet;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: sheet,
    builder: (context, child) => Transform.translate(
      offset: Offset(sheet.shown(entry) * sheet.travel, 0),
      child: child,
    ),
    child: const RedSheet(degrees: -0.5),
  );
}
