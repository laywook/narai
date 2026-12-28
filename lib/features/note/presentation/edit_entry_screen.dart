import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/question_font.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/action_bar.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/form_row.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/unsaved_changes_scope.dart';
import '../../deck/domain/deck.dart';
import '../../deck/presentation/labels.dart';
import '../../decoy/domain/decoy_pool.dart';
import '../../decoy/domain/decoy_validator.dart';
import '../../review/presentation/providers.dart';
import '../../review/presentation/review_text.dart';
import '../../settings/presentation/providers.dart';
import '../application/edit_entry.dart';
import '../domain/card.dart' hide Card;
import '../domain/entry.dart';
import '../domain/face.dart';
import 'ai_suggestion.dart';
import 'labels.dart';
import 'providers.dart';
import 'word_form.dart';

typedef EditEntryArguments = ({Deck deck, Entry entry});

const _kanjiField = Key('entry.kanji');
const _readingField = Key('entry.reading');
const _glossField = Key('entry.gloss');
const _partOfSpeechRow = Key('entry.partOfSpeechRow');
const _partOfSpeechField = Key('entry.partOfSpeech');
const _exampleJaField = Key('entry.exampleJa');
const _exampleTrField = Key('entry.exampleTr');
const _saveButton = Key('entry.save');

Key poolDecoyField(Face face, int index) =>
    Key('pool.${face.name}.decoy${index + 1}');

Key poolRegenerateButton(Face face) => Key('pool.${face.name}.regenerate');

Key poolNote(Face face) => Key('pool.${face.name}.note');

/// Edits an Entry in place and lets the user edit or regenerate each of its
/// Decoy Pools without touching Review history.
class EditEntryScreen extends ConsumerStatefulWidget {
  const EditEntryScreen({super.key, required this.deck, required this.entry});

  final Deck deck;
  final Entry entry;

  @override
  ConsumerState<EditEntryScreen> createState() => _EditEntryScreenState();
}

class _EditEntryScreenState extends ConsumerState<EditEntryScreen>
    with AiSuggestion {
  final _kanji = TextEditingController();
  final _reading = TextEditingController();
  final _gloss = TextEditingController();
  final _pos = TextEditingController();
  final _exampleJa = TextEditingController();
  final _exampleTr = TextEditingController();
  final _poolControllers = {
    for (final face in Face.values)
      face: List.generate(3, (_) => TextEditingController()),
  };
  final _poolFocus = {
    for (final face in Face.values) face: List.generate(3, (_) => FocusNode()),
  };
  final _kanjiFocus = FocusNode();
  final _readingFocus = FocusNode();
  final _glossFocus = FocusNode();
  final _posFocus = FocusNode();
  final _exampleJaFocus = FocusNode();
  final _exampleTrFocus = FocusNode();
  final _originalPools = <Face, List<String>>{};

  /// Why a pool still has offline Decoys after the last LLM upgrade.
  final _problems = <Face, List<RejectedDecoy>?>{};
  final _upgrading = <Face>{};
  final _manualPools = <Face>{};

  /// Pools this form saved short of three Decoys. Kept while a rejected Decoy
  /// holds the form open, so the later save still warns about them.
  final _refilledPools = <Face>{};

  /// The Entry as last saved; a rejected Decoy keeps the editor open after it.
  late Entry _entry = widget.entry;
  late WritingType _writingType;
  late bool _kanjiEnabled;
  bool _loaded = false;

  /// Whether the raw dictionary tags show below their friendly name.
  bool _tagsOpen = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final entry = _entry;
    _kanji.text = entry.kanji;
    _reading.text = entry.reading;
    _gloss.text = entry.gloss;
    _pos.text = entry.partOfSpeech.join(', ');
    _exampleJa.text = entry.exampleJa;
    _exampleTr.text = entry.exampleTr;
    _writingType = entry.writingType;
    _kanjiEnabled = entry.kanjiEnabled;
    _loadPools(Face.values);
  }

  @override
  void dispose() {
    _kanji.dispose();
    _reading.dispose();
    _gloss.dispose();
    _pos.dispose();
    _exampleJa.dispose();
    _exampleTr.dispose();
    for (final controllers in _poolControllers.values) {
      for (final controller in controllers) {
        controller.dispose();
      }
    }
    for (final node in [
      _kanjiFocus,
      _readingFocus,
      _glossFocus,
      _posFocus,
      _exampleJaFocus,
      _exampleTrFocus,
      ..._poolFocus.values.expand((nodes) => nodes),
    ]) {
      node.dispose();
    }
    super.dispose();
  }

  Future<void> _loadPools(List<Face> faces) async {
    final decoys = ref.read(decoyRepositoryProvider);
    for (final face in faces) {
      final pool = decoys == null
          ? null
          : await decoys.poolFor(_entry.id, face);
      if (!mounted) return;
      final items = pool?.decoys ?? const <String>[];
      _originalPools[face] = items;
      if (pool?.source == DecoySources.manual) {
        _manualPools.add(face);
      } else {
        _manualPools.remove(face);
      }
      _problems[face] = switch (pool?.source) {
        DecoySources.fallback || DecoySources.dictionary =>
          ref.read(upgradeDecoyPoolsProvider)?.problemFor(_entry.id, face),
        _ => null,
      };
      final controllers = _poolControllers[face]!;
      for (var index = 0; index < controllers.length; index++) {
        controllers[index].text = index < items.length ? items[index] : '';
      }
    }
    if (!mounted) return;
    setState(() => _loaded = true);
  }

  bool get _isDirty {
    if (!_loaded) return false;
    final entry = _entry;
    return _kanji.text != entry.kanji ||
        _reading.text != entry.reading ||
        _gloss.text != entry.gloss ||
        _pos.text != entry.partOfSpeech.join(', ') ||
        _exampleJa.text != entry.exampleJa ||
        _exampleTr.text != entry.exampleTr ||
        _writingType != entry.writingType ||
        _kanjiEnabled != entry.kanjiEnabled ||
        Face.values.any(_poolEdited);
  }

  bool _poolEdited(Face face) {
    final original = _originalPools[face] ?? const <String>[];
    final fields = _poolControllers[face]!;
    return [
      for (var index = 0; index < fields.length; index++)
        fields[index].text != (index < original.length ? original[index] : ''),
    ].contains(true);
  }

  /// The Decoy fields in screen order, so Next skips the regenerate buttons.
  List<FocusNode> get _decoyOrder => [
    for (final face in _answerFaces) ..._poolFocus[face]!,
  ];

  List<String> _partOfSpeech() => [
    for (final tag in _pos.text.split(','))
      if (tag.trim().isNotEmpty) tag.trim(),
  ];

  /// The Faces that have Decoys, in the order of the form's lines.
  List<Face> get _answerFaces {
    final faces = {for (final d in materialiseCards(_entry)) d.answer};
    return [
      for (final face in const [Face.reading, Face.kanji, Face.gloss])
        if (faces.contains(face)) face,
    ];
  }

  Future<void> _suggest() => requestSuggestion(
    () => ref
        .read(enrichEntryProvider)
        .call(
          word: _kanji.text.trim(),
          reading: _reading.text.trim(),
          language: widget.deck.language,
          partOfSpeech: _partOfSpeech(),
          currentGloss: _gloss.text,
        ),
  );

  /// Replaces the meaning and what was written for it. Too few Decoys leave
  /// the pool untouched, so saving a new Gloss refills it.
  void _acceptSuggestion() {
    final suggestion = this.suggestion;
    if (suggestion == null) return;
    setState(() {
      _gloss.text = suggestion.gloss;
      _exampleJa.text = suggestion.example
          .map((segment) => segment.text)
          .join();
      _exampleTr.text = suggestion.translation;
      final fields = _poolControllers[Face.gloss]!;
      if (suggestion.decoys.length >= fields.length) {
        for (var index = 0; index < fields.length; index++) {
          fields[index].text = suggestion.decoys[index];
        }
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final kanji = _kanji.text.trim();
    final gloss = _gloss.text.trim();
    if (_saving ||
        kanji.isEmpty ||
        _reading.text.trim().isEmpty ||
        gloss.isEmpty) {
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    final original = _entry;
    try {
      final result = await ref.read(editEntryProvider)(
        deck: widget.deck,
        original: _entry,
        kanji: kanji,
        reading: _reading.text,
        gloss: gloss,
        now: now,
        writingType: _writingType,
        kanjiEnabled: _kanjiEnabled,
        partOfSpeech: _partOfSpeech(),
        exampleJa: _exampleJa.text,
        exampleTr: _exampleTr.text,
      );
      switch (result) {
        case DuplicateEditedEntry():
          if (!mounted) return;
          setState(() => _saving = false);
          _show(l10n.duplicateEntry);
          return;
        case EntryEdited(:final entry):
          _entry = entry;
          final rejected = <String>[];
          final editPool = ref.read(editDecoyPoolProvider);
          final fill = ref.read(fillDecoyPoolsProvider);
          // The edit may have rewritten pools. Show the new Decoys in case the
          // form stays open, or a later save could write the old ones back.
          await _loadPools([
            for (final face in Face.values)
              if (!_poolEdited(face)) face,
          ]);
          if (editPool != null) {
            for (final face in Face.values) {
              final items = [
                for (final controller in _poolControllers[face]!)
                  if (controller.text.trim().isNotEmpty) controller.text.trim(),
              ];
              final previous = _originalPools[face] ?? const <String>[];
              if (!listEquals(items, previous)) {
                final refused = await editPool(
                  entry: entry,
                  answerFace: face,
                  decoys: items,
                  now: now,
                );
                // A field this edit just hid cannot be corrected here.
                if (_answerFaces.contains(face)) rejected.addAll(refused);
                if (refused.isNotEmpty) continue;
                _originalPools[face] = items;
                if (items.length == 3) continue;
                await fill?.forEntry(
                  entry,
                  deckId: widget.deck.id,
                  answerFaces: {face},
                  now: now,
                  entryChanged: entry.valueFor(face) != original.valueFor(face),
                  avoid: [
                    for (final item in previous)
                      if (!items.contains(item)) item,
                  ],
                );
                // A pool with no typed Decoy left may be upgraded by the LLM.
                final upgrade = ref.read(upgradeDecoyPoolsProvider);
                if (upgrade != null) unawaited(upgrade.run(now));
                await _loadPools([face]);
                _refilledPools.add(face);
              }
            }
          }
          if (!mounted) return;
          if (rejected.isNotEmpty) {
            setState(() => _saving = false);
            _focusDecoy(rejected);
            _show(l10n.decoysRejected(rejected.join(', ')));
            return;
          }
          if (_refilledPools.any(
            (face) =>
                _answerFaces.contains(face) && _originalPools[face]!.length < 3,
          )) {
            _show(l10n.decoysIncomplete);
          }
          // The form is saved, so leave without the unsaved-changes check.
          final navigator = Navigator.of(context);
          if (navigator.canPop()) navigator.pop(true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _show(l10n.saveError);
    }
  }

  /// Brings the first of the [rejected] Decoys into view, ready to be changed.
  void _focusDecoy(List<String> rejected) {
    for (final face in _answerFaces) {
      for (final (index, field) in _poolControllers[face]!.indexed) {
        if (!rejected.contains(field.text.trim())) continue;
        final node = _poolFocus[face]![index]..requestFocus();
        // Focus alone leaves the field under the message at the bottom.
        if (node.context case final context?) {
          Scrollable.ensureVisible(context, alignment: 0.2);
        }
        return;
      }
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    if (!await confirmDelete(
          context,
          name: _entry.kanji,
          nameStyle: studyTextStyle(
            ref.read(questionFamilyProvider),
            size: 38,
            line: 46,
          ),
          body: l10n.deleteEntryBody,
          action: l10n.deleteEntry,
        ) ||
        !mounted) {
      return;
    }
    try {
      await ref.read(entryRepositoryProvider).delete(_entry.id);
      if (!mounted) return;
      refreshAfterDelete(ref);
      // Nothing is left to save, so leave without the unsaved-changes check.
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) _show(l10n.deleteError);
    }
  }

  Future<void> _regeneratePool(Face face) async {
    final fill = ref.read(fillDecoyPoolsProvider);
    if (fill == null) return;
    final l10n = AppLocalizations.of(context);
    if (_manualPools.contains(face) && !await _confirmReplace(l10n)) return;
    if (!mounted) return;
    final now = DateTime.now();
    try {
      await fill.forEntry(
        _entry,
        deckId: widget.deck.id,
        answerFaces: {face},
        now: now,
        regenerate: true,
        replaceManual: true,
      );
      if (!mounted) return;
      final upgrading = face == Face.reading ? null : _awaitUpgrade(face, now);
      await _loadPools([face]);
      if (!mounted) return;
      if (_originalPools[face]!.length == 3) {
        _show(l10n.decoysRegenerated);
        return;
      }
      // Only an AI provider can still add some.
      await upgrading;
      if (!mounted ||
          _originalPools[face]!.length == 3 ||
          _poolEdited(face) ||
          _poolNote(face, l10n) != null) {
        return;
      }
      _show(l10n.decoysNotMade);
    } catch (_) {
      if (!mounted) return;
      _show(l10n.regenerateError);
    }
  }

  Future<bool> _confirmReplace(AppLocalizations l10n) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.replaceManualTitle),
        content: Text(l10n.replaceManualBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('pool.replaceManual'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.replaceManual),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  /// Shows the LLM's Decoys, or why there are none, once the upgrade ends.
  Future<void> _awaitUpgrade(Face face, DateTime now) async {
    final upgrade = ref.read(upgradeDecoyPoolsProvider);
    if (upgrade == null) return;
    setState(() => _upgrading.add(face));
    try {
      await upgrade.run(now);
    } catch (_) {
      // The pool keeps its offline Decoys and is retried later.
    }
    if (!mounted) return;
    setState(() => _upgrading.remove(face));
    // Text typed while waiting must not be replaced.
    if (!_saving && !_poolEdited(face)) await _loadPools([face]);
  }

  String? _poolNote(Face face, AppLocalizations l10n) {
    if (_upgrading.contains(face)) return l10n.aiDecoysWorking;
    final rejected = _problems[face];
    if (rejected == null) return null;
    if (rejected.isEmpty) return l10n.aiDecoysNoReply;
    return l10n.aiDecoysRejected(
      [
        for (final (:item, :reason) in rejected)
          '$item (${_rejectionLabel(reason, l10n)})',
      ].join(', '),
    );
  }

  void _show(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.editEntry)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final canSave =
        !_saving &&
        _kanji.text.trim().isNotEmpty &&
        _reading.text.trim().isNotEmpty &&
        _gloss.text.trim().isNotEmpty;

    final family = ref.watch(questionFamilyProvider);
    final decoyOrder = _decoyOrder;
    final tags = _partOfSpeech();
    return UnsavedChangesScope(
      listenable: Listenable.merge([
        _kanji,
        _reading,
        _gloss,
        _pos,
        _exampleJa,
        _exampleTr,
        ..._poolControllers.values.expand((fields) => fields),
      ]),
      isDirty: () => _isDirty,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.editEntry),
          actions: [FormDeckName(widget.deck.name)],
        ),
        bottomNavigationBar: AboveKeyboard(
          child: ActionBar([
            ActionBarItem(
              key: _saveButton,
              label: l10n.save,
              primary: true,
              onPressed: canSave ? _save : null,
            ),
          ]),
        ),
        body: PageBody(
          // Not a lazy list: Next and a refused Decoy must reach every field.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FaceField(
                  fieldKey: _readingField,
                  face: Face.reading,
                  controller: _reading,
                  focusNode: _readingFocus,
                  questionFamily: family,
                  onNext: _glossFocus.requestFocus,
                  onChanged: (_) => setState(clearSuggestion),
                ),
                FaceField(
                  fieldKey: _kanjiField,
                  face: Face.kanji,
                  controller: _kanji,
                  focusNode: _kanjiFocus,
                  questionFamily: family,
                  wordSize: formWordSize(context),
                  onNext: _readingFocus.requestFocus,
                  onChanged: (_) => setState(clearSuggestion),
                ),
                FaceField(
                  fieldKey: _glossField,
                  face: Face.gloss,
                  controller: _gloss,
                  focusNode: _glossFocus,
                  questionFamily: family,
                  onNext: _exampleJaFocus.requestFocus,
                  onChanged: (_) => setState(() {}),
                ),
                _ExampleFields(
                  japanese: _exampleJa,
                  translation: _exampleTr,
                  japaneseFocus: _exampleJaFocus,
                  translationFocus: _exampleTrFocus,
                  questionFamily: family,
                  onNext: _tagsOpen
                      ? _posFocus.requestFocus
                      : decoyOrder.first.requestFocus,
                ),
                suggestionControls(
                  onSuggest:
                      _saving ||
                          _kanji.text.trim().isEmpty ||
                          _reading.text.trim().isEmpty
                      ? null
                      : _suggest,
                  onAccept: _acceptSuggestion,
                ),
                WritingTypeFields(
                  type: _writingType,
                  hasKanji: containsKanji(_kanji.text.trim()),
                  kanjiEnabled: _kanjiEnabled,
                  onType: (type) => setState(() => _writingType = type),
                  onKanjiEnabled: (enabled) =>
                      setState(() => _kanjiEnabled = enabled),
                ),
                FormRow(
                  key: _partOfSpeechRow,
                  label: l10n.partOfSpeech,
                  value: tags.isEmpty
                      ? l10n.partOfSpeechUnset
                      : partOfSpeechLabel(tags, l10n),
                  open: _tagsOpen,
                  onTap: () => setState(() => _tagsOpen = !_tagsOpen),
                ),
                if (_tagsOpen)
                  TextField(
                    key: _partOfSpeechField,
                    controller: _pos,
                    focusNode: _posFocus,
                    autofocus: true,
                    textInputAction: TextInputAction.next,
                    onEditingComplete: decoyOrder.first.requestFocus,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      helperText: l10n.partOfSpeechHelp,
                      helperMaxLines: 3,
                    ),
                  ),
                const SizedBox(height: 32),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.decoyPools,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.decoyPoolsHelp,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                for (final face in _answerFaces)
                  _DecoyGroup(
                    face: face,
                    answer: switch (face) {
                      Face.kanji => _kanji,
                      Face.reading => _reading,
                      Face.gloss => _gloss,
                    }.text,
                    questionFamily: family,
                    note: _poolNote(face, l10n),
                    onRegenerate: () => _regeneratePool(face),
                    fields: [
                      for (final (index, controller)
                          in _poolControllers[face]!.indexed)
                        DecoyField(
                          fieldKey: poolDecoyField(face, index),
                          face: face,
                          number: index + 1,
                          controller: controller,
                          focusNode: _poolFocus[face]![index],
                          questionFamily: family,
                          onNext: switch (decoyOrder.indexOf(
                                _poolFocus[face]![index],
                              ) +
                              1) {
                            final next when next < decoyOrder.length =>
                              decoyOrder[next].requestFocus,
                            _ => null,
                          },
                        ),
                    ],
                  ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    key: const Key('entry.delete'),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: context.semanticColors.pen,
                    ),
                    onPressed: _saving ? null : _delete,
                    child: Text(l10n.deleteEntry),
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

/// The example sentence over its translation, sharing one line of the form.
class _ExampleFields extends StatelessWidget {
  const _ExampleFields({
    required this.japanese,
    required this.translation,
    required this.japaneseFocus,
    required this.translationFocus,
    required this.questionFamily,
    required this.onNext,
  });

  final TextEditingController japanese;
  final TextEditingController translation;
  final FocusNode japaneseFocus;
  final FocusNode translationFocus;
  final String? questionFamily;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final quiet = theme.colorScheme.onSurfaceVariant;

    Widget field(
      Key key,
      String label,
      TextEditingController controller,
      FocusNode focusNode,
      TextStyle style,
      VoidCallback onNext,
    ) => MergeSemantics(
      child: Semantics(
        label: label,
        child: TextField(
          key: key,
          controller: controller,
          focusNode: focusNode,
          maxLines: null,
          keyboardType: TextInputType.text,
          inputFormatters: [FilteringTextInputFormatter.singleLineFormatter],
          textInputAction: TextInputAction.next,
          onEditingComplete: onNext,
          style: style,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            hintText: label,
            maintainHintSize: false,
            hintStyle: theme.textTheme.bodyLarge?.copyWith(color: quiet),
          ),
        ),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                field(
                  _exampleJaField,
                  l10n.exampleSentence,
                  japanese,
                  japaneseFocus,
                  studyTextStyle(questionFamily, size: 20, line: 30),
                  translationFocus.requestFocus,
                ),
                field(
                  _exampleTrField,
                  l10n.exampleTranslation,
                  translation,
                  translationFocus,
                  theme.textTheme.bodyLarge!.copyWith(
                    fontSize: 16,
                    color: quiet,
                  ),
                  onNext,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ExcludeSemantics(
            child: Text(
              l10n.exampleLabel,
              style: theme.textTheme.bodySmall?.copyWith(color: quiet),
            ),
          ),
        ],
      ),
    );
  }
}

/// The wrong options for questions that ask for [face], next to the right one.
class _DecoyGroup extends StatelessWidget {
  const _DecoyGroup({
    required this.face,
    required this.answer,
    required this.questionFamily,
    required this.note,
    required this.onRegenerate,
    required this.fields,
  });

  final Face face;
  final String answer;
  final String? questionFamily;
  final String? note;
  final VoidCallback onRegenerate;
  final List<Widget> fields;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final quiet = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final name = faceLabel(face, l10n);
    final about = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: quiet),
              FaceText(
                answer,
                face: face,
                family: questionFamily,
                size: face == Face.kanji ? 26 : 24,
                glossSizes: const [21],
                color: context.semanticColors.pen,
              ),
            ],
          ),
        ),
        TextButton(
          key: poolRegenerateButton(face),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            textStyle: theme.textTheme.labelLarge?.copyWith(
              fontSize: 15,
              decoration: TextDecoration.underline,
            ),
          ),
          onPressed: onRegenerate,
          child: Text(
            l10n.regeneratePool,
            semanticsLabel: l10n.regeneratePoolOf(name),
          ),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.only(top: 12, bottom: 16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.colorScheme.onSurface, width: 2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (usesLargeText(context)) ...[
            about,
            ...fields,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 120, child: about),
                const SizedBox(width: 12),
                Expanded(child: Column(children: fields)),
              ],
            ),
          if (note case final note?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(note, key: poolNote(face), style: quiet),
              ),
            ),
        ],
      ),
    );
  }
}

String _rejectionLabel(DecoyRejection reason, AppLocalizations l10n) =>
    switch (reason) {
      DecoyRejection.duplicate => l10n.rejectedDuplicate,
      DecoyRejection.script => l10n.rejectedScript,
      DecoyRejection.length => l10n.rejectedLength,
      DecoyRejection.tooManyMeanings => l10n.rejectedMeanings,
      DecoyRejection.overlap => l10n.rejectedOverlap,
      DecoyRejection.alsoCorrect => l10n.rejectedAlsoCorrect,
    };
