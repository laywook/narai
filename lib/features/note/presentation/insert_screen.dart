import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/question_font.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/action_bar.dart';
import '../../../core/widgets/form_row.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/unsaved_changes_scope.dart';
import '../../deck/domain/deck.dart';
import '../../dictionary/domain/dictionary.dart';
import '../../settings/presentation/providers.dart';
import '../application/insert_entry.dart';
import '../domain/entry.dart';
import '../domain/face.dart';
import 'ai_suggestion.dart';
import 'providers.dart';
import 'word_form.dart';

const _kanjiField = Key('entry.kanji');
const _readingField = Key('entry.reading');
const _glossField = Key('entry.gloss');
const _saveButton = Key('entry.save');
const _saveAndAddButton = Key('entry.saveAndAdd');
const _decoysToggle = Key('entry.decoys');

/// As many as fit above a phone's keyboard.
const _firstMatches = 3;

Key decoyField(int index) => Key('entry.decoy${index + 1}');

/// Looks words up in the downloaded Dictionary Pack while the user types, then
/// turns the form into an Entry with its Cards.
class InsertScreen extends ConsumerStatefulWidget {
  const InsertScreen({super.key, required this.deck});

  final Deck deck;

  @override
  ConsumerState<InsertScreen> createState() => _InsertScreenState();
}

class _InsertScreenState extends ConsumerState<InsertScreen> with AiSuggestion {
  final _kanji = TextEditingController();
  final _reading = TextEditingController();
  final _gloss = TextEditingController();
  final _decoys = List.generate(3, (_) => TextEditingController());
  final _kanjiFocus = FocusNode();
  final _readingFocus = FocusNode();
  final _glossFocus = FocusNode();
  final _scroll = ScrollController();

  /// What an accepted suggestion wrote into each field. A field still holding
  /// that text belongs to the old word and is cleared with it.
  final _autoFilled = <TextEditingController, String>{};
  Timer? _debounce;
  int _request = 0;
  List<DictionaryWord>? _matches;
  bool _allMatches = false;
  bool _failed = false;
  bool _notReady = false;
  bool _composing = false;
  bool _readingEdited = false;
  bool _saving = false;
  WritingType _writingType = WritingType.kana;
  bool _kanjiEnabled = false;
  bool _decoysOpen = false;
  List<String> _partOfSpeech = const [];
  String? _hint;
  String _exampleJa = '';
  String _exampleTr = '';

  @override
  void initState() {
    super.initState();
    _kanji.addListener(_onKanjiCommitted);
  }

  /// Confirming IME text unchanged, as with plain kana, alters only the
  /// composing range, which `TextField.onChanged` does not report.
  void _onKanjiCommitted() {
    if (_composing && !_kanji.value.composing.isValid) {
      _onKanjiChanged(_kanji.text);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _kanji.dispose();
    _reading.dispose();
    _gloss.dispose();
    for (final decoy in _decoys) {
      decoy.dispose();
    }
    _kanjiFocus.dispose();
    _readingFocus.dispose();
    _glossFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool get _hasKanji => containsKanji(_kanji.text);

  void _onKanjiChanged(String text) {
    _debounce?.cancel();
    _composing = _kanji.value.composing.isValid;
    if (_composing) {
      _request++;
      return;
    }
    final request = ++_request;
    final query = text.trim();
    setState(() {
      clearSuggestion();
      _readingEdited = false;
      _partOfSpeech = const [];
      _writingType = writingTypeFor(query);
      _kanjiEnabled = false;
      _hint = null;
      _exampleJa = '';
      _exampleTr = '';
      if (query.isEmpty) {
        _matches = null;
        _failed = false;
        _notReady = false;
      }
      _reading.text = '';
      _clearAutoFilled();
    });
    if (query.isEmpty) return;
    _debounce = Timer(
      const Duration(milliseconds: 200),
      () => _lookup(query, request),
    );
  }

  void _clearAutoFilled() {
    _autoFilled.forEach((field, text) {
      if (field.text == text) field.clear();
    });
    _autoFilled.clear();
  }

  void _autoFill(TextEditingController field, String text) {
    field.text = text;
    _autoFilled[field] = text;
  }

  bool get _isDirty => [
    _kanji,
    _reading,
    _gloss,
    ..._decoys,
  ].any((field) => field.text.trim().isNotEmpty);

  /// Empties the form for the next word after a save.
  void _reset() {
    _composing = false;
    _debounce?.cancel();
    _request++;
    setState(() {
      clearSuggestion();
      for (final field in [_kanji, _reading, _gloss, ..._decoys]) {
        field.clear();
      }
      _autoFilled.clear();
      _matches = null;
      _allMatches = false;
      _failed = false;
      _notReady = false;
      _readingEdited = false;
      _decoysOpen = false;
      _writingType = WritingType.kana;
      _kanjiEnabled = false;
      _partOfSpeech = const [];
      _hint = null;
      _exampleJa = '';
      _exampleTr = '';
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _kanjiFocus.requestFocus();
  }

  Future<void> _lookup(String query, int request) async {
    try {
      final found = await ref.read(readingSourceProvider).search(query);
      if (!mounted || request != _request) return;
      final matches =
          ([...found]..sort((a, b) {
                int rank(DictionaryWord word) => word.headword == query
                    ? 0
                    : word.reading == query
                    ? 1
                    : 2;
                final byRank = rank(a).compareTo(rank(b));
                if (byRank != 0) return byRank;
                if (a.common != b.common) return a.common ? -1 : 1;
                final byLevel = (b.jlptLevel ?? 0).compareTo(a.jlptLevel ?? 0);
                if (byLevel != 0) return byLevel;
                return a.headword.compareTo(b.headword);
              }))
              .take(10)
              .toList(growable: false);
      final exact = matches.where((word) => word.headword == query).firstOrNull;
      final typedReading = matches
          .where((word) => word.reading == query)
          .firstOrNull;
      final word = exact ?? typedReading;
      setState(() {
        _matches = matches;
        _allMatches = false;
        _failed = false;
        _notReady = false;
        if (!_readingEdited && word != null) {
          _reading.text = word.reading;
          _partOfSpeech = word.partOfSpeech;
          _writingType = _typeFor(word);
        }
      });
    } on DictionaryNotReady {
      if (!mounted || request != _request) return;
      setState(() {
        _matches = null;
        _failed = false;
        _notReady = true;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _matches = null;
        _failed = true;
        _notReady = false;
      });
    }
  }

  /// The dictionary's `uk` tag wins over the spelling's script.
  WritingType _typeFor(DictionaryWord word) =>
      word.uk ? WritingType.kana : writingTypeFor(word.headword);

  void _select(DictionaryWord word) {
    _composing = false;
    _debounce?.cancel();
    _request++;
    setState(() {
      clearSuggestion();
      _kanji.text = word.headword;
      _reading.text = word.reading;
      _readingEdited = false;
      _partOfSpeech = word.partOfSpeech;
      _writingType = _typeFor(word);
      _kanjiEnabled = false;
      _hint = word.definition.isEmpty ? null : word.definition;
      _exampleJa = '';
      _exampleTr = '';
      _matches = null;
      _failed = false;
    });
  }

  Future<void> _suggest() async {
    if (_kanji.text.trim().isEmpty || _reading.text.trim().isEmpty) return;
    await requestSuggestion(
      () => ref
          .read(enrichEntryProvider)
          .call(
            word: _kanji.text.trim(),
            reading: _reading.text.trim(),
            language: widget.deck.language,
            partOfSpeech: _partOfSpeech,
            senseHint: _hint,
          ),
    );
  }

  /// Keeps typed input; the suggestion only fills empty fields. Its remaining
  /// Decoy candidates stay in the cached payload for the pool pipeline.
  void _acceptSuggestion() {
    final suggestion = this.suggestion;
    if (suggestion == null) return;
    setState(() {
      if (_gloss.text.trim().isEmpty) _autoFill(_gloss, suggestion.gloss);
      var next = 0;
      for (final field in _decoys) {
        if (field.text.trim().isNotEmpty) continue;
        if (next >= suggestion.decoys.length) break;
        _autoFill(field, suggestion.decoys[next++]);
        _decoysOpen = true;
      }
      _exampleJa = suggestion.example.map((segment) => segment.text).join();
      _exampleTr = suggestion.translation;
    });
  }

  Future<void> _save({bool addAnother = false}) async {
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
    try {
      final result = await ref.read(insertEntryProvider)(
        deck: widget.deck,
        kanji: kanji,
        reading: _reading.text,
        gloss: gloss,
        now: DateTime.now(),
        writingType: _writingType,
        kanjiEnabled: _kanjiEnabled,
        partOfSpeech: _partOfSpeech,
        exampleJa: _exampleJa,
        exampleTr: _exampleTr,
        manualDecoys: [
          for (final decoy in _decoys)
            if (decoy.text.trim().isNotEmpty) decoy.text.trim(),
        ],
      );
      if (!mounted) return;
      setState(() => _saving = false);
      switch (result) {
        case EntryInserted():
          if (addAnother) {
            _reset();
            _show(l10n.entrySaved(kanji));
            return;
          }
          // The form is saved, so leave without the unsaved-changes check.
          final navigator = Navigator.of(context);
          if (navigator.canPop()) navigator.pop();
        case DuplicateEntry():
          _show(l10n.duplicateEntry);
        case RejectedDecoys(:final decoys):
          setState(() => _decoysOpen = true);
          _show(l10n.decoysRejected(decoys.join(', ')));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _show(l10n.saveError);
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canSave =
        !_saving &&
        _kanji.text.trim().isNotEmpty &&
        _reading.text.trim().isNotEmpty &&
        _gloss.text.trim().isNotEmpty;

    final family = ref.watch(questionFamilyProvider);
    final quiet = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    // Large text shows the whole definition.
    final shortHint = _hint != null && !usesLargeText(context);
    final typedDecoys = [
      for (final decoy in _decoys)
        if (decoy.text.trim().isNotEmpty) decoy.text.trim(),
    ];

    return UnsavedChangesScope(
      listenable: Listenable.merge([_kanji, _reading, _gloss, ..._decoys]),
      isDirty: () => _isDirty,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.addEntry),
          actions: [FormDeckName(widget.deck.name)],
        ),
        bottomNavigationBar: AboveKeyboard(
          child: ActionBar([
            ActionBarItem(
              key: _saveAndAddButton,
              label: l10n.saveAndAddAnother,
              onPressed: canSave ? () => _save(addAnother: true) : null,
            ),
            ActionBarItem(
              key: _saveButton,
              label: l10n.save,
              primary: true,
              onPressed: canSave ? _save : null,
            ),
          ]),
        ),
        body: PageBody(
          // Not a lazy list: Next must reach a field below many results.
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FaceField(
                  fieldKey: _readingField,
                  face: Face.reading,
                  hint:
                      _readingEdited ||
                          _failed ||
                          _notReady ||
                          (_matches?.isEmpty ?? false)
                      ? l10n.readingHint
                      : l10n.readingAutomatic,
                  controller: _reading,
                  focusNode: _readingFocus,
                  questionFamily: family,
                  onNext: _glossFocus.requestFocus,
                  onChanged: (_) {
                    _readingEdited = true;
                    setState(() {
                      clearSuggestion();
                      _exampleJa = '';
                      _exampleTr = '';
                    });
                  },
                ),
                FaceField(
                  fieldKey: _kanjiField,
                  face: Face.kanji,
                  hint: l10n.wordHint,
                  controller: _kanji,
                  focusNode: _kanjiFocus,
                  questionFamily: family,
                  autofocus: true,
                  wordSize: formWordSize(context),
                  onNext: _readingFocus.requestFocus,
                  onChanged: _onKanjiChanged,
                ),
                if (_notReady)
                  _LookupMessage(l10n.dictionaryNotReady)
                else if (_failed)
                  _LookupMessage(l10n.lookupError, isError: true)
                else if (_matches case final matches? when matches.isEmpty)
                  _LookupMessage(l10n.dictionaryNoMatch)
                else if (_matches case final matches?) ...[
                  for (final word in matches.take(
                    _allMatches ? matches.length : _firstMatches,
                  ))
                    _Suggestion(
                      word: word,
                      questionFamily: family,
                      onTap: () => _select(word),
                    ),
                  if (!_allMatches && matches.length > _firstMatches)
                    FormRow(
                      label: l10n.moreMatches(matches.length - _firstMatches),
                      open: false,
                      onTap: () => setState(() => _allMatches = true),
                    ),
                ],
                FaceField(
                  fieldKey: _glossField,
                  face: Face.gloss,
                  controller: _gloss,
                  focusNode: _glossFocus,
                  questionFamily: family,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                Text(
                  _hint == null
                      ? l10n.glossLanguageHelp(widget.deck.language.name)
                      : l10n.dictionaryHint(_hint!),
                  maxLines: shortHint ? 2 : null,
                  overflow: shortHint ? TextOverflow.ellipsis : null,
                  style: quiet,
                ),
                const SizedBox(height: 12),
                suggestionControls(
                  onSuggest:
                      _kanji.text.trim().isEmpty || _reading.text.trim().isEmpty
                      ? null
                      : _suggest,
                  onAccept: _acceptSuggestion,
                ),
                WritingTypeFields(
                  type: _writingType,
                  hasKanji: _hasKanji,
                  kanjiEnabled: _kanjiEnabled,
                  onType: (type) => setState(() => _writingType = type),
                  onKanjiEnabled: (enabled) =>
                      setState(() => _kanjiEnabled = enabled),
                ),
                FormRow(
                  key: _decoysToggle,
                  label: l10n.meaningDecoys,
                  value: _decoysOpen
                      ? null
                      : typedDecoys.isEmpty
                      ? l10n.decoysAutomatic
                      : typedDecoys.join(', '),
                  open: _decoysOpen,
                  onTap: () => setState(() => _decoysOpen = !_decoysOpen),
                ),
                if (_decoysOpen)
                  for (final (index, decoy) in _decoys.indexed)
                    DecoyField(
                      fieldKey: decoyField(index),
                      face: Face.gloss,
                      number: index + 1,
                      controller: decoy,
                      questionFamily: family,
                      onNext: index < _decoys.length - 1
                          ? FocusScope.of(context).nextFocus
                          : null,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LookupMessage extends StatelessWidget {
  const _LookupMessage(this.message, {this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        message,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: isError
              ? theme.colorScheme.error
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _Suggestion extends StatelessWidget {
  const _Suggestion({
    required this.word,
    required this.questionFamily,
    required this.onTap,
  });

  final DictionaryWord word;
  final String? questionFamily;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final large = usesLargeText(context);
    final quiet = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: 12,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 12,
                      children: [
                        Text(
                          word.headword,
                          style: studyTextStyle(
                            questionFamily,
                            size: 22,
                            line: 28,
                          ),
                        ),
                        if (word.headword != word.reading)
                          Text(
                            word.reading,
                            // The same line height keeps one baseline.
                            style: studyTextStyle(
                              questionFamily,
                              size: 16,
                              line: 28,
                              color: context.semanticColors.pen,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (word.jlptLevel case final level?)
                    Text(l10n.jlptLevel(level), style: quiet),
                ],
              ),
              if (word.definition.isNotEmpty)
                Text(
                  word.definition,
                  maxLines: large ? null : 1,
                  overflow: large ? null : TextOverflow.ellipsis,
                  style: quiet,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
