import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Keeps a screen's content inside the safe area and, on tablets and in
/// landscape, no wider than is comfortable to read.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child});

  static const maxWidth = 640.0;

  /// The side space that lines content up with a [PageBody] on pages whose
  /// bars or sheets reach the screen's edges.
  static EdgeInsets gutters(BuildContext context) {
    final side = max(0.0, (MediaQuery.sizeOf(context).width - maxWidth) / 2);
    final insets = MediaQuery.paddingOf(context);
    return EdgeInsets.only(
      left: max(side + 24, insets.left),
      right: max(side + 24, insets.right),
    );
  }

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: SizedBox(width: maxWidth, child: child),
    ),
  );
}

/// A page's own name, for pages without a title in their app bar.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    namesRoute: true,
    child: Text(
      text,
      locale: const Locale('ja'),
      style: Theme.of(context).textTheme.headlineMedium,
    ),
  );
}
