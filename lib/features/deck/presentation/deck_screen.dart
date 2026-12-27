import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/action_bar.dart';
import '../../../core/widgets/answer_oval.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/page_body.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/repositories.dart';
import '../../settings/domain/settings.dart';
import '../../settings/presentation/providers.dart';
import '../domain/deck.dart';
import 'entry_row.dart';
import 'providers.dart';

/// A Deck's words. Red strips can cover their Readings and Glosses, so the
/// list doubles as a self-test before a Review.
class DeckScreen extends ConsumerStatefulWidget {
  const DeckScreen({super.key, required this.deck});

  final Deck deck;

  @override
  ConsumerState<DeckScreen> createState() => _DeckScreenState();
}

class _DeckScreenState extends ConsumerState<DeckScreen> {
  final _search = TextEditingController();

  /// While searching, Back closes the search before it leaves the page.
  LocalHistoryEntry? _searching;

  /// The switch as just tapped, ahead of the saved setting.
  bool? _covered;

  /// Entries whose strip is lifted on its own.
  final _lifted = <int>{};

  Deck get _deck => widget.deck;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openSearch() {
    final entry = LocalHistoryEntry(
      onRemove: () {
        _searching = null;
        if (mounted) setState(_search.clear);
      },
    );
    ModalRoute.of(context)?.addLocalHistoryEntry(entry);
    setState(() => _searching = entry);
  }

  Future<void> _setCovered(bool covered) async {
    setState(() {
      _covered = covered;
      _lifted.clear();
    });
    try {
      final repository = ref.read(settingsRepositoryProvider);
      final settings = await repository.load();
      await repository.save(settings.copyWith(coverAnswers: covered));
      if (mounted) ref.invalidate(appSettingsProvider);
    } catch (_) {
      if (mounted) _show(AppLocalizations.of(context).settingsSaveError);
    }
  }

  Future<void> _open(String route, Object arguments) async {
    await Navigator.of(context).pushNamed(route, arguments: arguments);
    if (mounted) _refresh();
  }

  void _refresh() {
    ref.invalidate(entriesProvider(_deck.id));
    ref.invalidate(deckProvider(_deck.id));
    ref.invalidate(decksProvider);
  }

  Future<void> _regenerate(Entry entry) async {
    final fill = ref.read(fillDecoyPoolsProvider);
    if (fill == null) return;
    final upgrade = ref.read(upgradeDecoyPoolsProvider);
    final l10n = AppLocalizations.of(context);
    try {
      final now = DateTime.now();
      await fill.forEntry(entry, deckId: _deck.id, now: now, regenerate: true);
      if (upgrade != null) unawaited(upgrade.run(now));
      if (!mounted) return;
      _refresh();
      _show(l10n.decoysRegenerated);
    } catch (_) {
      if (mounted) _show(l10n.regenerateError);
    }
  }

  void _show(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final deck = ref.watch(deckProvider(_deck.id)).value ?? _deck;
    final entries = ref.watch(entriesProvider(_deck.id));
    final hasEntries = entries.value?.isNotEmpty ?? false;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: _searching == null
            ? null
            : TextField(
                key: const Key('deck.search'),
                controller: _search,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(hintText: l10n.searchEntries),
              ),
        actions: [
          if (_searching case final searching?)
            IconButton(
              key: const Key('deck.closeSearch'),
              tooltip: l10n.closeSearch,
              icon: const Icon(Icons.close),
              onPressed: searching.remove,
            )
          else ...[
            if (hasEntries)
              IconButton(
                key: const Key('deck.openSearch'),
                tooltip: l10n.searchEntries,
                icon: const Icon(Icons.search),
                onPressed: _openSearch,
              ),
            IconButton(
              key: const Key('deck.openSettings'),
              tooltip: l10n.deckSettings,
              icon: const Icon(Icons.tune),
              onPressed: () => _open(Routes.deckSettings, deck),
            ),
          ],
          const SizedBox(width: 8),
        ],
      ),
      bottomNavigationBar: entries.hasValue ? _bar(deck, hasEntries) : null,
      body: entries.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) =>
            LoadError(onRetry: () => ref.invalidate(entriesProvider(_deck.id))),
        data: (entries) => _list(deck, entries),
      ),
    );
  }

  Widget _bar(Deck deck, bool hasEntries) {
    final l10n = AppLocalizations.of(context);
    final dueCount = ref
        .watch(decksProvider)
        .value
        ?.where((summary) => summary.deck.id == deck.id)
        .firstOrNull
        ?.dueCount;
    return ActionBar([
      ActionBarItem(
        key: const Key('deck.addEntry'),
        label: l10n.addEntry,
        primary: !hasEntries || dueCount == 0,
        onPressed: () => _open(Routes.insert, deck),
      ),
      // With nothing due, Review still opens to say why.
      if (hasEntries)
        ActionBarItem(
          key: const Key('deck.startReview'),
          label: dueCount == null || dueCount == 0
              ? l10n.review
              : l10n.reviewCards(dueCount),
          primary: dueCount != 0,
          trailing: const Icon(Icons.arrow_forward),
          onPressed: () => _open(Routes.review, deck),
        ),
    ]);
  }

  Widget _list(Deck deck, List<EntryWithCards> entries) {
    final l10n = AppLocalizations.of(context);
    final font = ref.watch(questionFontControllerProvider);
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    final covered = _covered ?? settings.coverAnswers;
    final filtered = _search.text.trim().isNotEmpty;
    final found = [
      for (final item in entries)
        if (item.entry.matches(_search.text)) item,
    ];

    return ListenableBuilder(
      listenable: font,
      builder: (context, _) => CustomScrollView(
        slivers: [
          if (_searching == null)
            SliverToBoxAdapter(
              child: _Header(
                deck: deck,
                entryCount: entries.length,
                covered: covered,
                onCovered: _setCovered,
              ),
            ),
          if (found.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: entries.isEmpty
                    ? Icons.menu_book_outlined
                    : Icons.search_off,
                message: entries.isEmpty
                    ? l10n.noEntries
                    : l10n.noMatchingEntries,
              ),
            )
          else ...[
            // The search field brings a line of its own.
            if (_searching == null)
              SliverToBoxAdapter(
                child: Container(
                  height: 2,
                  margin: PageBody.gutters(context).copyWith(top: 10),
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            SliverList.builder(
              itemCount: found.length,
              itemBuilder: (context, index) {
                final EntryWithCards(:entry, :failedPools) = found[index];
                final lifted = _lifted.contains(entry.id);
                return EntryRow(
                  key: ValueKey(entry.id),
                  index: index,
                  entry: entry,
                  failed: failedPools.isNotEmpty,
                  questionFamily: font.familyFor(settings.questionFont),
                  // Matches must show why they match.
                  strip: !covered || filtered
                      ? StripPosition.away
                      : lifted
                      ? StripPosition.lifted
                      : StripPosition.covering,
                  onEdit: () =>
                      _open(Routes.editEntry, (deck: deck, entry: entry)),
                  onLift: () => setState(
                    () => lifted
                        ? _lifted.remove(entry.id)
                        : _lifted.add(entry.id),
                  ),
                  onRetry: () => _regenerate(entry),
                );
              },
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.deck,
    required this.entryCount,
    required this.covered,
    required this.onCovered,
  });

  final Deck deck;
  final int entryCount;
  final bool covered;
  final ValueChanged<bool> onCovered;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final quiet = text.bodyMedium?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: PageBody.gutters(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageTitle(deck.name),
          const SizedBox(height: 3),
          Text(l10n.deckSummary(entryCount, deck.language.name), style: quiet),
          if (entryCount > 0) ...[
            const SizedBox(height: 15),
            OvalChoice(
              key: const Key('deck.cover'),
              selected: covered,
              ovalWidth: 24,
              gap: 14,
              onTap: () => onCovered(!covered),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.coverAnswers, style: text.titleSmall),
                  Text(
                    covered ? l10n.coverOnHelp : l10n.coverOffHelp,
                    style: quiet,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
