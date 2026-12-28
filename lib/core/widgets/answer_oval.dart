import 'package:material_ui/material_ui.dart';

/// The oval filled in on an answer sheet: an option's number, a radio button,
/// a checkbox or a switch. Decorative; [OvalChoice] carries the meaning.
class AnswerOval extends StatelessWidget {
  const AnswerOval({
    super.key,
    required this.filled,
    this.width = 30,
    this.label,
    this.enabled = true,
  });

  final bool filled;
  final double width;
  final String? label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = enabled ? theme.colorScheme.onSurface : theme.disabledColor;
    return Container(
      width: width,
      height: width * 46 / 30,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: filled ? ink : null,
        shape: OvalBorder(side: BorderSide(color: ink, width: 2)),
      ),
      child: label == null
          ? null
          : Text(
              label!,
              // The digit must stay inside its oval at every text size.
              textScaler: TextScaler.noScaling,
              style: theme.textTheme.titleSmall?.copyWith(
                fontSize: width * 16 / 30,
                height: 1,
                color: filled ? theme.colorScheme.surface : ink,
              ),
            ),
    );
  }
}

/// An [AnswerOval] and its [child], tapped as one control: a radio button when
/// it belongs to a [radio] group, otherwise a checkbox.
class OvalChoice extends StatelessWidget {
  const OvalChoice({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    this.radio = false,
    this.ovalWidth = 30,
    this.gap = 22,
    this.minHeight = 48,
    this.above,
  });

  final bool selected;

  /// Null disables the control.
  final VoidCallback? onTap;
  final Widget child;
  final bool radio;
  final double ovalWidth;
  final double gap;
  final double minHeight;

  /// Shown over the oval as part of the control, such as a sample.
  final Widget? above;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: radio,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ?above,
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Row(
                children: [
                  AnswerOval(
                    filled: selected,
                    width: ovalWidth,
                    enabled: onTap != null,
                  ),
                  SizedBox(width: gap),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The options of a question that takes up most of a page, one per row under
/// the line that opens the group.
class OvalChoices<T extends Enum> extends StatelessWidget {
  const OvalChoices({
    super.key,
    required this.name,
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.minHeight,
  });

  /// Starts each option's key.
  final String name;
  final Map<T, Widget> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, option) in options.keys.indexed)
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: index == 0
                    ? BorderSide(color: scheme.onSurface, width: 2)
                    : BorderSide(color: scheme.outlineVariant),
              ),
            ),
            child: OvalChoice(
              key: Key('$name.${option.name}'),
              radio: true,
              selected: option == selected,
              minHeight: minHeight,
              onTap: () => onSelected(option),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: options[option],
              ),
            ),
          ),
      ],
    );
  }
}
