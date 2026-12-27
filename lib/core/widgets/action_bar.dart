import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'page_body.dart';

/// One tappable part of an [ActionBar]. [primary] fills it with the main
/// action's colour; a null [onPressed] disables it and removes the fill.
class ActionBarItem {
  const ActionBarItem({
    required this.label,
    required this.onPressed,
    this.key,
    this.primary = false,
    this.trailing,
  });

  final Key? key;
  final String label;
  final VoidCallback? onPressed;
  final bool primary;

  /// Sits at the far end, such as an arrow or a card count.
  final Widget? trailing;
}

/// The screen's main action, flush with the left, right and bottom edges. For
/// [Scaffold.bottomNavigationBar]. The last item takes the spare width.
class ActionBar extends StatelessWidget {
  const ActionBar(this.items, {super.key});

  final List<ActionBarItem> items;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final screen = MediaQuery.sizeOf(context).width;
    final insets = MediaQuery.paddingOf(context);
    // On wide screens the labels line up with the page above.
    final gutter = max(0.0, (screen - PageBody.maxWidth) / 2) + 24;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, item) in items.indexed)
              _sized(
                last: index == items.length - 1,
                maxWidth: screen / items.length,
                child: _ActionButton(
                  item,
                  padding: EdgeInsets.fromLTRB(
                    index == 0 ? max(gutter, insets.left) : 24,
                    12,
                    index == items.length - 1 ? max(gutter, insets.right) : 24,
                    max(18, insets.bottom),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sized({
    required bool last,
    required double maxWidth,
    required Widget child,
  }) => last
      ? Expanded(child: child)
      : ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton(this.item, {required this.padding});

  final ActionBarItem item;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = item.onPressed != null;
    final filled = item.primary && enabled;
    final ink = !enabled
        ? theme.disabledColor
        : filled
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurface;

    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: filled ? theme.colorScheme.primary : theme.colorScheme.surface,
        child: InkWell(
          key: item.key,
          onTap: item.onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 88),
            child: Padding(
              padding: padding,
              child: IconTheme.merge(
                data: IconThemeData(color: ink),
                child: DefaultTextStyle.merge(
                  style: theme.textTheme.bodyLarge?.copyWith(color: ink),
                  // Large text moves the trailing part below the label.
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    runAlignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      Text(
                        item.label,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: item.primary ? 21 : 18,
                          color: ink,
                        ),
                      ),
                      ?item.trailing,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
