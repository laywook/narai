import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/paper_stack.dart';
import '../../deck/domain/deck.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import '../domain/session.dart';
import 'hanko_stamp.dart';
import 'providers.dart';
import 'review_text.dart';

/// The end of a session: its score and the words that were missed.
class FinishView extends StatelessWidget {
  const FinishView({
    super.key,
    required this.deck,
    required this.totals,
    required this.missed,
    required this.questionFamily,
  });

  final Deck deck;
  final SessionTotals totals;
  final List<SessionAnswer> missed;
  final String? questionFamily;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListView(
      padding: PageBody.gutters(context).copyWith(top: 16, bottom: 24),
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.sessionFinished,
            style: theme.textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.roundScore(totals.correct, totals.answers),
          style: theme.textTheme.bodyLarge?.copyWith(
            fontSize: 21,
            height: 30 / 21,
          ),
        ),
        const SizedBox(height: 44),
        if (missed.isNotEmpty) ...[
          _MissedWords(
            deck: deck,
            missed: missed,
            questionFamily: questionFamily,
          ),
          const SizedBox(height: 32),
        ],
        SessionSeal(size: 146, averageMs: totals.averageMs),
      ],
    );
  }
}

/// Nothing to review: no Card is due, or today's Reviews are used up.
class NothingToReview extends ConsumerWidget {
  const NothingToReview({super.key, required this.reason});

  final ReviewEndReason reason;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final count = ref.watch(reviewCountProvider).value;
    final limit = reason == ReviewEndReason.dailyLimit;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            PaperIcon(
              limit
                  ? Icons.hourglass_bottom_rounded
                  : Icons.event_available_outlined,
            ),
            const SizedBox(height: 16),
            Text(
              limit ? l10n.reviewDailyLimit : l10n.noCardsDue,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            if (count != null) ...[
              const SizedBox(height: 8),
              Text(
                l10n.reviewCount(count),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The 習 seal that closes a session, beside its closing figures.
class SessionSeal extends ConsumerWidget {
  const SessionSeal({super.key, required this.size, this.averageMs});

  final double size;

  /// Left out where the page already says it.
  final int? averageMs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final averageMs = this.averageMs;
    final count = ref.watch(reviewCountProvider).value;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 16,
      children: [
        Expanded(
          child: Text(
            [
              if (averageMs != null)
                l10n.averageTime(secondsText(context, averageMs)),
              if (count != null) l10n.reviewCount(count),
            ].join('\n'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: HankoStamp(size: size),
        ),
      ],
    );
  }
}

class _MissedWords extends ConsumerStatefulWidget {
  const _MissedWords({
    required this.deck,
    required this.missed,
    required this.questionFamily,
  });

  final Deck deck;
  final List<SessionAnswer> missed;
  final String? questionFamily;

  @override
  ConsumerState<_MissedWords> createState() => _MissedWordsState();
}

class _MissedWordsState extends ConsumerState<_MissedWords> {
  /// The words as they are now, null once deleted: Edit saves what it is given,
  /// so it must never open with what this session started from.
  final Map<int, Entry?> _latest = {};

  Future<void> _edit(Entry entry) async {
    try {
      final latest = await _reload(entry.id);
      if (latest == null || !mounted) return;
      await Navigator.of(context).pushNamed(
        Routes.editEntry,
        arguments: (deck: widget.deck, entry: latest),
      );
      await _reload(entry.id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).loadError)),
      );
    }
  }

  Future<Entry?> _reload(int id) async {
    final entry = await ref.read(studyRepositoryProvider).entryById(id);
    if (mounted) setState(() => _latest[id] = entry);
    return entry;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final rows = [
      for (final answer in widget.missed)
        if (_latest.containsKey(answer.card.entry.id)
                ? _latest[answer.card.entry.id]
                : answer.card.entry
            case final entry?)
          _MissedRow(
            entry: entry,
            chosen: answer.review.chosen,
            chosenFace: answer.card.card.answerFace,
            questionFamily: widget.questionFamily,
            onTap: () => _edit(entry),
          ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.missedWords(rows.length),
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 12),
        Divider(height: 2, thickness: 2, color: theme.colorScheme.onSurface),
        ...rows,
      ],
    );
  }
}

class _MissedRow extends StatelessWidget {
  const _MissedRow({
    required this.entry,
    required this.chosen,
    required this.chosenFace,
    required this.questionFamily,
    required this.onTap,
  });

  final Entry entry;
  final String chosen;
  final Face chosenFace;
  final String? questionFamily;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final quiet = theme.colorScheme.onSurfaceVariant;
    final pen = context.semanticColors.pen;
    final large = usesLargeText(context);
    final word = FaceText(
      entry.kanji,
      face: Face.kanji,
      family: questionFamily,
      size: 44,
    );
    final meaning = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (entry.hasReading)
          FaceText(
            entry.reading,
            face: Face.reading,
            family: questionFamily,
            size: 19,
            color: pen,
          ),
        FaceText(
          entry.gloss,
          face: Face.gloss,
          family: questionFamily,
          size: 17,
          color: pen,
        ),
      ],
    );
    final choice = Column(
      crossAxisAlignment: large
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text(
          l10n.yourChoice,
          style: theme.textTheme.bodySmall?.copyWith(color: quiet),
        ),
        FaceText(
          chosen,
          face: chosenFace,
          family: questionFamily,
          size: 18,
          color: quiet,
          struck: true,
        ),
      ],
    );

    return Semantics(
      button: true,
      onTapHint: l10n.editEntry,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: large
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [word, meaning, choice],
                )
              : Row(
                  children: [
                    SizedBox(width: 100, child: word),
                    const SizedBox(width: 12),
                    Expanded(child: meaning),
                    const SizedBox(width: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 110),
                      child: choice,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
