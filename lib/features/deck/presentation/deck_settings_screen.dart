import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/action_bar.dart';
import '../../../core/widgets/answer_oval.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/section_header.dart';
import '../../note/domain/card.dart';
import '../../note/domain/face.dart';
import '../../review/presentation/providers.dart';
import '../../review/presentation/review_text.dart';
import '../../settings/presentation/providers.dart';
import '../domain/deck.dart';
import 'labels.dart';

/// One Deck's directions, Decoys and deletion. What applies to every Deck is
/// in Settings.
class DeckSettingsScreen extends ConsumerStatefulWidget {
  const DeckSettingsScreen({super.key, required this.deck});

  final Deck deck;

  @override
  ConsumerState<DeckSettingsScreen> createState() => _DeckSettingsScreenState();
}

class _DeckSettingsScreenState extends ConsumerState<DeckSettingsScreen> {
  late final _directions = widget.deck.enabledDirections.toSet();
  bool _saving = false;
  bool _regenerating = false;

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      final addedCards = await ref
          .read(deckRepositoryProvider)
          .saveEnabledDirections(widget.deck.id, _directions, now);
      if (addedCards > 0) {
        // The new Cards stay out of review until their Decoys are ready. Their
        // jobs are saved, so a failure here is retried later.
        final upgrade = ref.read(upgradeDecoyPoolsProvider);
        await ref
            .read(fillDecoyPoolsProvider)
            ?.fillDeck(widget.deck.id, now)
            .catchError((_) {});
        if (upgrade != null) unawaited(upgrade.run(now));
      }
      if (!mounted) return;
      planReminder(ref);
      Navigator.of(context).maybePop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _show(l10n.settingsSaveError);
    }
  }

  Future<void> _regenerate() async {
    final fill = ref.read(fillDecoyPoolsProvider);
    if (fill == null || _regenerating) return;
    final upgrade = ref.read(upgradeDecoyPoolsProvider);
    final l10n = AppLocalizations.of(context);
    setState(() => _regenerating = true);
    String message;
    try {
      final now = DateTime.now();
      final complete = await fill.regenerateDeck(widget.deck.id, now);
      message = complete ? l10n.decoysRegenerated : l10n.decoysStillMissing;
      if (upgrade != null) unawaited(upgrade.run(now));
    } catch (_) {
      message = l10n.regenerateError;
    }
    if (!mounted) return;
    setState(() => _regenerating = false);
    _show(message);
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    try {
      final entries = await ref
          .read(entryRepositoryProvider)
          .all(widget.deck.id);
      if (!mounted ||
          !await confirmDelete(
            context,
            name: widget.deck.name,
            body: l10n.deleteDeckBody(entries.length),
            action: l10n.deleteDeck,
          ) ||
          !mounted) {
        return;
      }
      await ref.read(deckRepositoryProvider).delete(widget.deck.id);
      if (!mounted) return;
      refreshAfterDelete(ref);
      // Past the Deck's own page, which has nothing left to show.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (_) {
      if (mounted) _show(l10n.deleteError);
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _toggle(CardDirection direction) {
    setState(() {
      if (!_directions.contains(direction)) {
        _directions.add(direction);
      } else if (_directions.length > 1) {
        _directions.remove(direction);
      } else {
        _show(AppLocalizations.of(context).selectDirection);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final quiet = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: ActionBar([
        ActionBarItem(
          key: const Key('settings.save'),
          label: l10n.save,
          primary: true,
          onPressed: _saving ? null : _save,
        ),
      ]),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            PageTitle(widget.deck.name),
            const SizedBox(height: 3),
            Text(
              l10n.deckLanguageFixed(widget.deck.language.name),
              style: quiet,
            ),
            SectionHeader(l10n.deckDirections),
            _Directions(
              language: widget.deck.language,
              selected: _directions,
              onToggle: _toggle,
            ),
            const SizedBox(height: 12),
            Text(l10n.directionsHelp, style: quiet),
            const SizedBox(height: 26),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const Key('deck.regenerate'),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: _regenerating ? null : _regenerate,
                child: Text(l10n.regenerateDecoys),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const Key('deck.delete'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: context.semanticColors.pen,
                ),
                onPressed: _delete,
                child: Text(l10n.deleteDeck),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Every direction as an oval, where a prompt's row meets its answer's column.
/// Large text gets a list instead.
class _Directions extends ConsumerWidget {
  const _Directions({
    required this.language,
    required this.selected,
    required this.onToggle,
  });

  final GlossLanguage language;
  final Set<CardDirection> selected;
  final ValueChanged<CardDirection> onToggle;

  static const _column = 72.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final questionFamily = ref.watch(questionFamilyProvider);

    Key key(CardDirection direction) =>
        Key('direction.${direction.prompt.name}.${direction.answer.name}');
    String label(CardDirection direction) => l10n.directionLabel(
      faceLabel(direction.prompt, l10n),
      faceLabel(direction.answer, l10n),
    );
    Widget row(Widget child, {double line = 1}) => Container(
      constraints: const BoxConstraints(minHeight: 44),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            width: line,
            color: line == 1
                ? theme.colorScheme.outlineVariant
                : theme.colorScheme.onSurface,
          ),
        ),
      ),
      child: child,
    );

    if (usesLargeText(context)) {
      return Column(
        children: [
          for (final (index, direction) in allCardDirections.indexed)
            row(
              line: index == 0 ? 2 : 1,
              OvalChoice(
                key: key(direction),
                selected: selected.contains(direction),
                gap: 14,
                onTap: () => onToggle(direction),
                child: Text(label(direction), style: theme.textTheme.bodyLarge),
              ),
            ),
        ],
      );
    }

    Widget cell(CardDirection direction) => MergeSemantics(
      child: Semantics(
        checked: selected.contains(direction),
        label: label(direction),
        child: InkWell(
          key: key(direction),
          onTap: () => onToggle(direction),
          child: Center(
            child: AnswerOval(filled: selected.contains(direction)),
          ),
        ),
      ),
    );

    return Column(
      children: [
        // Every oval names its own direction to screen readers.
        ExcludeSemantics(
          child: row(
            line: 2,
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.directionCorner,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                for (final face in Face.values)
                  SizedBox(
                    width: _column,
                    child: Text(
                      faceLabel(face, l10n),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(fontSize: 16),
                    ),
                  ),
              ],
            ),
          ),
        ),
        for (final prompt in Face.values)
          row(
            SizedBox(
              height: 76,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ExcludeSemantics(
                        child: FaceText(
                          _sample(prompt),
                          face: prompt,
                          family: questionFamily,
                          size: prompt == Face.kanji ? 34 : 24,
                          glossSizes: const [21],
                        ),
                      ),
                    ),
                  ),
                  for (final answer in Face.values)
                    SizedBox(
                      width: _column,
                      child: prompt == answer
                          ? null
                          : cell(CardDirection(prompt, answer)),
                    ),
                ],
              ),
            ),
          ),
        const Divider(height: 1),
      ],
    );
  }

  String _sample(Face face) => switch (face) {
    Face.kanji => '友達',
    Face.reading => 'ともだち',
    Face.gloss => switch (language) {
      GlossLanguage.id => 'teman',
      GlossLanguage.en => 'friend',
    },
  };
}
