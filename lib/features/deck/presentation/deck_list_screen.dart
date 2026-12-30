import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/question_font.dart';
import '../../../core/widgets/dictionary_banner.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/paper_stack.dart';
import '../../settings/presentation/providers.dart';
import '../domain/deck.dart';
import 'create_deck_screen.dart';
import 'providers.dart';

/// Home: the Decks, or the form for the first one while there are none.
class DeckListScreen extends ConsumerWidget {
  const DeckListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(decksProvider)
      .when(
        // No header yet: which of the two pages follows is still unknown.
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (error, stackTrace) => _page(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: LoadError(
                error: error,
                stackTrace: stackTrace,
                onRetry: () => ref.invalidate(decksProvider),
              ),
            ),
          ],
        ),
        data: (decks) => decks.isEmpty
            ? const CreateDeckScreen(first: true)
            : _page(
                dueToday: ref.watch(dueTodayProvider).value,
                slivers: _decks(context, ref, decks),
              ),
      );

  Widget _page({int? dueToday, required List<Widget> slivers}) => Scaffold(
    body: PageBody(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _Header(dueToday: dueToday)),
          const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            sliver: SliverToBoxAdapter(child: DictionaryBanner()),
          ),
          ...slivers,
        ],
      ),
    ),
  );

  List<Widget> _decks(
    BuildContext context,
    WidgetRef ref,
    List<DeckWithCounts> decks,
  ) {
    final questionFamily = ref.watch(questionFamilyProvider);
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(24, 23, 24, 0),
        sliver: SliverList.builder(
          itemCount: decks.length,
          itemBuilder: (context, index) => _DeckRow(
            index: index,
            summary: decks[index],
            questionFamily: questionFamily,
            onTap: () =>
                _pushAndRefresh(context, ref, Routes.deck, decks[index].deck),
            onReview: () =>
                _pushAndRefresh(context, ref, Routes.review, decks[index].deck),
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: _CreateDeck(
          onTap: () => _pushAndRefresh(context, ref, Routes.createDeck),
        ),
      ),
    ];
  }

  Future<void> _pushAndRefresh(
    BuildContext context,
    WidgetRef ref,
    String route, [
    Object? arguments,
  ]) async {
    await Navigator.of(context).pushNamed(route, arguments: arguments);
    ref.invalidate(decksProvider);
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.dueToday});

  /// Null until it is counted.
  final int? dueToday;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: PageTitle(l10n.decksTitle)),
              const SettingsButton(),
            ],
          ),
          Text(
            // An empty line keeps the Decks from moving once it is counted.
            switch (dueToday) {
              null => '',
              0 => l10n.nothingToday,
              final count => l10n.dueToday(count),
            },
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeckRow extends StatelessWidget {
  const _DeckRow({
    required this.index,
    required this.summary,
    required this.questionFamily,
    required this.onTap,
    required this.onReview,
  });

  final int index;
  final DeckWithCounts summary;
  final String? questionFamily;
  final VoidCallback onTap;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final deck = summary.deck;
    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 172),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            border: Border(
              top: index == 0
                  ? BorderSide(color: scheme.onSurface, width: 2)
                  : BorderSide(color: scheme.outlineVariant),
            ),
          ),
          child: Row(
            children: [
              _WordCard(
                summary.nextWord,
                degrees: const [-3.0, 2.5, -2.0][index % 3],
                questionFamily: questionFamily,
              ),
              const SizedBox(width: 21),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            deck.name,
                            locale: const Locale('ja'),
                            style: theme.textTheme.titleLarge,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                    Text(
                      l10n.entriesCount(summary.entryCount),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: 16,
                        height: 23 / 16,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (summary.dueCount > 0)
                      FilledButton(
                        key: Key('deck.review.${deck.id}'),
                        onPressed: onReview,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(l10n.reviewCards(summary.dueCount)),
                            ),
                            const Icon(Icons.arrow_forward, size: 20),
                          ],
                        ),
                      )
                    else
                      Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          l10n.nothingToday,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A Deck's cards with [word] on the front one, written downwards. Blank
/// without a word. Decorative: the row beside it says what matters.
class _WordCard extends StatelessWidget {
  const _WordCard(
    this.word, {
    required this.degrees,
    required this.questionFamily,
  });

  final String? word;
  final double degrees;
  final String? questionFamily;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Transform.rotate(
      angle: degrees * pi / 180,
      child: SizedBox(
        width: 86 + 2 * PaperStack.inset,
        height: 114 + 2 * PaperStack.inset,
        child: PaperStack(
          stacked: true,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  for (final character in (word ?? '').characters)
                    RotatedBox(
                      // Written downwards, the long-vowel mark stands upright.
                      quarterTurns: character == 'ー' ? 1 : 0,
                      child: Text(
                        character,
                        textScaler: TextScaler.noScaling,
                        style: studyTextStyle(
                          questionFamily,
                          size: 43,
                          line: 47,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CreateDeck extends StatelessWidget {
  const _CreateDeck({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        key: const Key('deck.create'),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.add),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).createDeck,
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
