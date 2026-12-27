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
    final gutters = PageBody.gutters(context);
    // The first item leaves the main label room for its longest word.
    final main = TextPainter(
      text: TextSpan(
        text: items.last.label,
        style: _labelStyle(Theme.of(context), items.last),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final sideWidth =
        (screen - main.minIntrinsicWidth.ceil() - 24 - gutters.right).clamp(
          screen * 0.4,
          screen * 0.6,
        );
    main.dispose();
    // Above a keyboard there is no gesture bar to clear, and little room.
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;

    // A Container keeps its line clear of the buttons' own colour.
    return Container(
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
                maxWidth: sideWidth / max(1, items.length - 1),
                child: _ActionButton(
                  item,
                  divided: index > 0,
                  minHeight: typing ? 64 : 88,
                  padding: EdgeInsets.fromLTRB(
                    index == 0 ? gutters.left : 24,
                    12,
                    index == items.length - 1 ? gutters.right : 24,
                    typing ? 12 : max(18, MediaQuery.paddingOf(context).bottom),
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

/// Lifts a form's [ActionBar] out from behind the keyboard, where a [Scaffold]
/// leaves it, unless that would cover the form, as on a phone in landscape.
class AboveKeyboard extends StatelessWidget {
  const AboveKeyboard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final room = MediaQuery.sizeOf(context).height - keyboard;
    return Padding(
      padding: EdgeInsets.only(bottom: room < 400 ? 0 : keyboard),
      child: child,
    );
  }
}

TextStyle? _labelStyle(ThemeData theme, ActionBarItem item) =>
    theme.textTheme.titleMedium?.copyWith(fontSize: item.primary ? 21 : 18);

class _ActionButton extends StatelessWidget {
  const _ActionButton(
    this.item, {
    required this.divided,
    required this.minHeight,
    required this.padding,
  });

  final ActionBarItem item;

  /// Draws a line before an item that has no fill to set it apart.
  final bool divided;
  final double minHeight;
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
        shape: divided && !filled
            ? Border(left: BorderSide(color: theme.colorScheme.outlineVariant))
            : null,
        child: InkWell(
          key: item.key,
          onTap: item.onPressed,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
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
                        style: _labelStyle(theme, item)?.copyWith(color: ink),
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
