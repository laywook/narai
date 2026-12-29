import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/question_font.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/answer_oval.dart';
import '../../../core/widgets/form_row.dart';
import '../../../core/widgets/measure_text.dart';
import '../../deck/presentation/labels.dart';
import '../domain/entry.dart';
import '../domain/face.dart';
import 'labels.dart';

/// How large a form shows the word: smaller above a keyboard, and smaller
/// still in landscape, where hardly one line is left to type in.
double formWordSize(BuildContext context) {
  final room =
      MediaQuery.sizeOf(context).height -
      MediaQuery.viewInsetsOf(context).bottom;
  return room < 300
      ? 36
      : room < 500
      ? 64
      : 100;
}

/// One of an Entry's three lines, as large as it is shown in a Review. Long
/// Japanese shrinks to fit its line; a long Gloss wraps.
class FaceField extends StatelessWidget {
  const FaceField({
    super.key,
    required this.fieldKey,
    required this.face,
    required this.controller,
    required this.focusNode,
    required this.questionFamily,
    required this.onChanged,
    this.onNext,
    this.wordSize = 100,
    this.hint,
    this.autofocus = false,
  });

  final Key fieldKey;
  final Face face;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String? questionFamily;
  final ValueChanged<String> onChanged;

  /// Where the keyboard's Next key goes. Without it the key says Done.
  final VoidCallback? onNext;

  /// See [formWordSize].
  final double wordSize;

  /// Shown in an empty word or Reading. A Gloss has its own.
  final String? hint;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final pen = context.semanticColors.pen;
    final scaler = MediaQuery.textScalerOf(context);
    final label = faceLabel(face, l10n);
    final quiet = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    final hintStyle = theme.textTheme.headlineSmall!.copyWith(
      color: quiet.color,
    );

    Widget field(TextStyle style, double padding) => TextField(
      key: fieldKey,
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      style: style,
      maxLines: face == Face.gloss ? null : 1,
      keyboardType: TextInputType.text,
      inputFormatters: [FilteringTextInputFormatter.singleLineFormatter],
      textInputAction: onNext == null
          ? TextInputAction.done
          : TextInputAction.next,
      onEditingComplete: onNext,
      onChanged: onChanged,
      decoration: InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(vertical: padding),
        hintText: face == Face.gloss ? l10n.glossHint : hint,
        // A hint that wraps must not leave an empty line under the text.
        maintainHintSize: false,
        hintStyle: hintStyle.copyWith(
          fontSize: style.fontSize,
          height: style.height,
        ),
        focusedBorder: face == Face.kanji
            ? null
            : UnderlineInputBorder(
                borderSide: BorderSide(color: pen, width: 2),
              ),
        suffixIconConstraints: const BoxConstraints(),
        suffixIcon: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(label, textScaler: scaler, style: quiet),
          ),
        ),
      ),
    );

    return MergeSemantics(
      child: Semantics(
        label: label,
        child: face == Face.gloss
            ? field(theme.textTheme.headlineSmall!.copyWith(color: pen), 12)
            : MediaQuery.withNoTextScaling(
                child: LayoutBuilder(
                  builder: (context, box) => ListenableBuilder(
                    listenable: controller,
                    builder: (context, _) {
                      final isWord = face == Face.kanji;
                      final full = isWord ? wordSize : scaler.scale(28);
                      final height = isWord
                          ? max(48.0, wordSize * 1.24)
                          : full * 1.3 + 14;
                      TextStyle style(double size) => studyTextStyle(
                        questionFamily,
                        size: size,
                        line: size * 1.16,
                        color: isWord ? null : pen,
                      );
                      final labelWidth = measureText(
                        context,
                        label,
                        quiet,
                        textScaler: scaler,
                      ).width;
                      // The label, its gap and the cursor.
                      final room = box.maxWidth - labelWidth - 16;
                      // An empty field takes its hint's size: a hint sits on
                      // the text's baseline, at the foot of a tall field.
                      final empty = hint != null && controller.text.isEmpty;
                      final most = empty ? min(full, scaler.scale(25)) : full;
                      final width = measureText(
                        context,
                        empty ? hint! : controller.text,
                        empty
                            ? hintStyle.copyWith(fontSize: most)
                            : style(most),
                      ).width;
                      final size = width <= room
                          ? most
                          : max(24.0, most * room / width);
                      return field(style(size), (height - size * 1.16) / 2);
                    },
                  ),
                ),
              ),
      ),
    );
  }
}

/// A wrong option the user may write for a question that asks for [face].
class DecoyField extends StatelessWidget {
  const DecoyField({
    super.key,
    required this.fieldKey,
    required this.face,
    required this.number,
    required this.controller,
    required this.questionFamily,
    this.focusNode,
    this.onNext,
  });

  final Key fieldKey;
  final Face face;
  final int number;
  final TextEditingController controller;
  final String? questionFamily;
  final FocusNode? focusNode;

  /// Where the keyboard's Next key goes. Without it the key says Done.
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Semantics(
        label: l10n.decoyOf(faceLabel(face, l10n), number),
        child: TextField(
          key: fieldKey,
          controller: controller,
          focusNode: focusNode,
          maxLines: null,
          keyboardType: TextInputType.text,
          inputFormatters: [FilteringTextInputFormatter.singleLineFormatter],
          textInputAction: onNext == null
              ? TextInputAction.done
              : TextInputAction.next,
          onEditingComplete: onNext,
          style: face == Face.gloss
              ? theme.textTheme.bodyLarge!.copyWith(fontSize: 20, height: 1.4)
              : studyTextStyle(
                  questionFamily,
                  size: face == Face.kanji ? 26 : 24,
                  line: 32,
                ),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            hintText: l10n.meaningDecoy(number),
            hintStyle: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// How the word is written and, for a usually-kana word that has a kanji
/// spelling, whether to study that spelling too.
class WritingTypeFields extends StatelessWidget {
  const WritingTypeFields({
    super.key,
    required this.type,
    required this.hasKanji,
    required this.kanjiEnabled,
    required this.onType,
    required this.onKanjiEnabled,
  });

  final WritingType type;
  final bool hasKanji;
  final bool kanjiEnabled;
  final ValueChanged<WritingType> onType;
  final ValueChanged<bool> onKanjiEnabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        PopupMenuButton<WritingType>(
          key: const Key('entry.writingType'),
          tooltip: '',
          initialValue: type,
          position: PopupMenuPosition.under,
          // Any shift to the right opens the menu under the value.
          offset: const Offset(1, 0),
          onSelected: onType,
          itemBuilder: (context) => [
            for (final type in WritingType.values)
              PopupMenuItem(
                value: type,
                child: Text(writingTypeLabel(type, l10n)),
              ),
          ],
          child: FormRowContent(
            label: l10n.writingType,
            value: writingTypeLabel(type, l10n),
          ),
        ),
        if (type != WritingType.kanji && hasKanji)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: OvalChoice(
              key: const Key('entry.kanjiEnabled'),
              selected: kanjiEnabled,
              ovalWidth: 24,
              gap: 14,
              onTap: () => onKanjiEnabled(!kanjiEnabled),
              child: Text(
                l10n.kanjiDirections,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ),
      ],
    );
  }
}

/// The Deck a form belongs to, at the far end of its app bar.
class FormDeckName extends StatelessWidget {
  const FormDeckName(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width * 0.4,
    ),
    padding: const EdgeInsets.only(left: 12, right: 24),
    // An app bar limits its title to the same size.
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.34,
      child: Text(
        name,
        locale: const Locale('ja'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    ),
  );
}
