import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/question_font.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/red_sheet.dart';
import '../../note/domain/entry.dart';
import '../../review/presentation/review_text.dart';

/// Where a row's red strip is: over the answer, slid aside with its end still
/// in reach, or off the page.
enum StripPosition { covering, lifted, away }

/// How far the strip reaches past the answer on both sides.
const _overlap = 4.0;

/// One word of a Deck. While its [strip] is in use, the word opens Edit and
/// the answer beside it moves the strip; otherwise the whole row opens Edit.
class EntryRow extends StatelessWidget {
  const EntryRow({
    super.key,
    required this.index,
    required this.entry,
    required this.failed,
    required this.questionFamily,
    required this.strip,
    required this.onEdit,
    required this.onLift,
    required this.onRetry,
  });

  final int index;
  final Entry entry;

  /// Some of its Decoys could not be made.
  final bool failed;
  final String? questionFamily;
  final StripPosition strip;
  final VoidCallback onEdit;
  final VoidCallback onLift;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final gutters = PageBody.gutters(context);
    // Large text puts the answer below the word instead of beside it.
    final stacked = usesLargeText(context);

    final word = Text(
      entry.kanji,
      maxLines: 1,
      style: studyTextStyle(questionFamily, size: 40, line: 48),
    );
    final fittedWord = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: word,
    );
    final answer = _Answer(
      index: index,
      entry: entry,
      questionFamily: questionFamily,
      strip: strip,
      onLift: onLift,
      // The answer reaches the screen's edge, where a lifted strip waits.
      padding: EdgeInsets.only(
        left: stacked ? gutters.left : 0,
        top: stacked ? 4 : 14,
        right: gutters.right,
        bottom: 15,
      ),
    );

    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        onTap: onEdit,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (stacked) ...[
              Padding(padding: gutters.copyWith(top: 14), child: fittedWord),
              answer,
            ] else
              Stack(
                children: [
                  // First, so that it is read out before its answer.
                  Positioned(
                    left: gutters.left,
                    top: 0,
                    bottom: 0,
                    width: 124,
                    child: fittedWord,
                  ),
                  Padding(
                    padding: EdgeInsets.only(left: gutters.left + 138),
                    child: answer,
                  ),
                ],
              ),
            if (failed)
              Padding(
                padding: gutters,
                child: Wrap(
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      l10n.decoyPoolFailed,
                      style: theme.textTheme.bodyMedium,
                    ),
                    TextButton(
                      key: Key('entry.retry.${entry.id}'),
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      onPressed: onRetry,
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              ),
            Container(
              height: 1,
              margin: gutters,
              color: theme.colorScheme.outlineVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _Answer extends StatelessWidget {
  const _Answer({
    required this.index,
    required this.entry,
    required this.questionFamily,
    required this.strip,
    required this.onLift,
    required this.padding,
  });

  final int index;
  final Entry entry;
  final String? questionFamily;
  final StripPosition strip;
  final VoidCallback onLift;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final pen = context.semanticColors.pen;
    final inUse = strip != StripPosition.away;

    return Semantics(
      container: inUse,
      button: inUse ? true : null,
      excludeSemantics: inUse,
      onTap: inUse ? onLift : null,
      label: switch (strip) {
        StripPosition.covering => l10n.showAnswer(entry.kanji),
        StripPosition.lifted => [
          if (entry.hasReading) entry.reading,
          entry.gloss,
          l10n.hideAnswer(entry.kanji),
        ].join('. '),
        StripPosition.away => null,
      },
      child: InkWell(
        key: Key('entry.answer.${entry.id}'),
        onTap: inUse ? onLift : null,
        child: Padding(
          padding: padding,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: 50,
                  minWidth: double.infinity,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (entry.hasReading)
                      Text(
                        entry.reading,
                        style: studyTextStyle(
                          questionFamily,
                          size: 18,
                          line: 25,
                          color: pen,
                        ),
                      ),
                    Text(
                      entry.gloss,
                      style: theme.textTheme.bodyLarge?.copyWith(color: pen),
                    ),
                  ],
                ),
              ),
              Positioned.fill(
                left: -_overlap,
                right: -_overlap,
                child: _Strip(index: index, position: strip),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The red strip on its way between [StripPosition]s.
class _Strip extends StatefulWidget {
  const _Strip({required this.index, required this.position});

  final int index;
  final StripPosition position;

  @override
  State<_Strip> createState() => _StripState();
}

class _StripState extends State<_Strip> {
  static const _tilts = [-1.2, 0.8, 0.9, -0.7, -1.3, 0.8, -0.9, 1.1, -0.8, 1.0];

  int _delay = 0;

  @override
  void didUpdateWidget(_Strip old) {
    super.didUpdateWidget(old);
    if (old.position == widget.position) return;
    // The switch moves every strip, one row after another. A strip lifted by
    // hand follows at once.
    final bySwitch =
        old.position == StripPosition.away ||
        widget.position == StripPosition.away;
    _delay = bySwitch ? 32 * min(widget.index, 12) : 0;
  }

  @override
  Widget build(BuildContext context) {
    final total = 300 + _delay;
    return LayoutBuilder(
      builder: (context, box) => TweenAnimationBuilder<double>(
        tween: Tween(end: widget.position.index.toDouble()),
        duration: motion(context, total),
        curve: Interval(
          _delay / total,
          1,
          curve: const Cubic(0.3, 0.75, 0.2, 1),
        ),
        builder: (context, at, _) {
          if (at >= 2) return const SizedBox.shrink();
          final width = box.maxWidth;
          final away = MediaQuery.sizeOf(context).width;
          final tilt = _tilts[widget.index % _tilts.length];
          final (shift, degrees) = at <= 1
              ? (width * at, lerpDouble(tilt, 2.4, at)!)
              : (lerpDouble(width, away, at - 1)!, lerpDouble(2.4, 5, at - 1)!);
          return Transform.translate(
            offset: Offset(shift, 0),
            // A wide strip tilts less, or its ends would bare the answer.
            child: RedSheet(degrees: degrees * min(1, 212 / width)),
          );
        },
      ),
    );
  }
}
