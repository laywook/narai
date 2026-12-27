import 'package:material_ui/material_ui.dart';

import 'page_body.dart';

/// The name of a detail, with its [value] at the far end and a line below.
class FormRowContent extends StatelessWidget {
  const FormRowContent({
    super.key,
    required this.label,
    this.value,
    this.trailing = const Icon(Icons.chevron_right),
    this.style,
    this.valueStyle,
    this.minHeight = 54,
  });

  final String label;
  final String? value;

  /// Null when the row neither opens a page nor unfolds.
  final Widget? trailing;
  final TextStyle? style;
  final TextStyle? valueStyle;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quiet = theme.colorScheme.onSurfaceVariant;
    final stacked = usesLargeText(context);
    final name = Text(label, style: style ?? theme.textTheme.bodyLarge);
    final end = IconTheme.merge(
      data: IconThemeData(color: quiet),
      child: trailing ?? const SizedBox.shrink(),
    );
    final shown = value == null
        ? null
        : Text(
            value!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: stacked ? null : TextAlign.end,
            style:
                valueStyle ?? theme.textTheme.bodyLarge?.copyWith(color: quiet),
          );
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: shown == null || stacked
            ? [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [name, ?shown],
                  ),
                ),
                end,
              ]
            : [
                Flexible(child: name),
                const SizedBox(width: 12),
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: shown),
                      end,
                    ],
                  ),
                ),
              ],
      ),
    );
  }
}

/// A detail that opens another page or, with [open] set, the fields below it.
/// A null [onTap] disables it.
class FormRow extends StatelessWidget {
  const FormRow({
    super.key,
    required this.label,
    required this.onTap,
    this.open,
    this.value,
    this.valueStyle,
    this.chevron = true,
    this.minHeight = 54,
  });

  final String label;
  final String? value;
  final TextStyle? valueStyle;
  final bool? open;

  /// Off for a row that acts at once instead of opening something.
  final bool chevron;
  final double minHeight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      enabled: onTap != null,
      expanded: open,
      child: InkWell(
        onTap: onTap,
        child: FormRowContent(
          label: label,
          value: value,
          valueStyle: valueStyle,
          minHeight: minHeight,
          style: onTap == null
              ? theme.textTheme.bodyLarge?.copyWith(color: theme.disabledColor)
              : null,
          trailing: chevron
              ? Icon(open ?? false ? Icons.expand_less : Icons.chevron_right)
              : null,
        ),
      ),
    );
  }
}
