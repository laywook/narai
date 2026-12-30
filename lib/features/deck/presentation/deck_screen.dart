import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/action_bar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/page_body.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/repositories.dart';
import '../../settings/presentation/providers.dart';
import '../domain/deck.dart';
import 'answer_sheet.dart';
import 'entry_row.dart';
import 'providers.dart';

/// A Deck's words. A red sheet covers their Readings and Glosses, so the list
/// doubles as a self-test before a Review.
class DeckScreen extends ConsumerStatefulWidget {
  const DeckScreen({super.key, required this.deck});

  final Deck deck;

  @override
  ConsumerState<DeckScreen> createState() => _DeckScreenState();
}

class _DeckScreenState extends ConsumerState<DeckScreen>
    with SingleTickerProviderStateMixin {
  final _search = TextEditingController();

  /// While searching, Back closes the search before it leaves the page.
  LocalHistoryEntry? _searching;

  /// Covers every answer again on each visit.
  late final _sheet = AnswerSheet(this);
  final _listKey = GlobalKey();

  Deck get _deck => widget.deck;

  @override
  void dispose() {
    _sheet.dispose();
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

  Future<Object?> _open(String route, Object arguments) async {
    final result = await Navigator.of(context)
        .pushNamed(route, arguments: arguments);
    if (mounted) _refresh();
    return result;
  }

  Future<void> _edit(Deck deck, Entry entry) async {
    final saved = await _open(Routes.editEntry, (deck: deck, entry: entry));
    // The change is in sight.
    if (mounted && saved == true) _sheet.open(entry.id);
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
        error: (error, stackTrace) => LoadError(
          error: error,
          stackTrace: stackTrace,
          onRetry: () => ref.invalidate(entriesProvider(_deck.id)),
        ),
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
    final questionFamily = ref.watch(questionFamilyProvider);
    // Matches must show why they match.
    final filtered = _search.text.trim().isNotEmpty;
    // A failure has a line of its own, which the sheet leaves free.
    final rows = [
      for (final EntryWithCards(:entry, :failedPools) in entries)
        if (entry.matches(_search.text)) ...[
          (entry: entry, failed: failedPools.isNotEmpty, failure: false),
          if (failedPools.isNotEmpty)
            (entry: entry, failed: true, failure: true),
        ],
    ];
    _sheet
      ..keepOnly({for (final item in entries) item.entry.id})
      ..travel =
          MediaQuery.sizeOf(context).width -
          AnswerSheetHeader.edge(context) -
          AnswerSheetHeader.edgeInSight(context)
      ..reduceMotion = MediaQuery.disableAnimationsOf(context);

    return CustomScrollView(
      slivers: [
        if (_searching == null)
          SliverToBoxAdapter(
            child: _Header(deck: deck, entryCount: entries.length),
          ),
        if (rows.isEmpty)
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
          if (!filtered)
            PinnedHeaderSliver(
              child: AnswerSheetHeader(
                sheet: _sheet,
                listKey: _listKey,
                shareOf: (index) => rows[index].failure
                    ? 1
                    : _sheet.shown(rows[index].entry.id),
              ),
            ),
          SliverList.builder(
            key: _listKey,
            itemCount: rows.length,
            itemBuilder: (context, index) {
              final (:entry, :failed, :failure) = rows[index];
              return Column(
                key: ValueKey((entry.id, failure)),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (failure)
                    _FailedDecoys(
                      entryId: entry.id,
                      onRetry: () => _regenerate(entry),
                    )
                  else
                    EntryRow(
                      entry: entry,
                      questionFamily: questionFamily,
                      sheet: filtered ? null : _sheet,
                      onEdit: () => _edit(deck, entry),
                    ),
                  if (failure || !failed)
                    Container(
                      height: 1,
                      margin: PageBody.gutters(context),
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                ],
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.deck, required this.entryCount});

  final Deck deck;
  final int entryCount;

  @override
  Widget build(BuildContext context) => Padding(
    padding: PageBody.gutters(context).copyWith(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageTitle(deck.name),
        const SizedBox(height: 3),
        Text(
          AppLocalizations.of(context)
              .deckSummary(entryCount, deck.language.name),
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    ),
  );
}

/// Says that some Decoys of the word above could not be made.
class _FailedDecoys extends StatelessWidget {
  const _FailedDecoys({required this.entryId, required this.onRetry});

  final int entryId;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: PageBody.gutters(context)
          .copyWith(right: AnswerSheetHeader.edgeInSight(context) + 8),
      child: Wrap(
        spacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            l10n.decoyPoolFailed,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          TextButton(
            key: Key('entry.retry.$entryId'),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: onRetry,
            child: Text(l10n.retry),
          ),
        ],
      ),
    );
  }
}
