import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// A labelled number above zero, typed or changed one at a time. A typed number
/// applies when the field loses focus; an invalid one goes back to [value].
class NumberStepper extends StatefulWidget {
  const NumberStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.fieldKey,
    this.decimal = false,
  });

  final String label;
  final num value;

  /// Given a whole number unless [decimal] is set.
  final ValueChanged<num> onChanged;
  final Key? fieldKey;
  final bool decimal;

  @override
  State<NumberStepper> createState() => _NumberStepperState();
}

class _NumberStepperState extends State<NumberStepper> {
  final _text = TextEditingController();
  late final _focus = FocusNode()..addListener(_onFocusChange);
  late NumberFormat _format;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _format = NumberFormat(
      '0.##',
      Localizations.localeOf(context).toLanguageTag(),
    );
    if (!_focus.hasFocus) _show(widget.value);
  }

  @override
  void didUpdateWidget(NumberStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _show(widget.value);
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _show(num value) => _text.text = _format.format(value);

  /// The typed number, or null when it is empty, broken or not above zero.
  num? get _typed {
    final text = _text.text.trim();
    // Both decimal marks work, whichever one the keyboard offers.
    final value = widget.decimal
        ? double.tryParse(text.replaceAll(',', '.'))
        : int.tryParse(text);
    return value == null || value <= 0 ? null : value;
  }

  void _onFocusChange() {
    if (!_focus.hasFocus) _apply(_typed ?? widget.value);
  }

  void _apply(num value) {
    _show(value);
    if (value != widget.value) widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Row(
        children: [
          Expanded(
            // The field below carries the label for screen readers.
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(widget.label, style: theme.textTheme.bodyLarge),
              ),
            ),
          ),
          const SizedBox(width: 12),
          ValueListenableBuilder(
            valueListenable: _text,
            builder: (context, _, _) {
              final current = _typed ?? widget.value;
              return IconButton(
                tooltip: l10n.decreaseNumber(widget.label),
                onPressed: current > 1 ? () => _apply(current - 1) : null,
                icon: const Icon(Icons.remove),
              );
            },
          ),
          MergeSemantics(
            child: Semantics(
              label: widget.label,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48),
                child: IntrinsicWidth(
                  child: TextField(
                    key: widget.fieldKey,
                    controller: _text,
                    focusNode: _focus,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(fontSize: 21),
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: widget.decimal,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(widget.decimal ? '[0-9.,]' : '[0-9]'),
                      ),
                      LengthLimitingTextInputFormatter(6),
                    ],
                    // Only a focused number is underlined.
                    decoration: const InputDecoration(
                      isCollapsed: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 9),
                      enabledBorder: InputBorder.none,
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.increaseNumber(widget.label),
            onPressed: () => _apply((_typed ?? widget.value) + 1),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}
