import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Text this large needs room of its own, so rows stack instead of squeezing.
bool usesLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 13;

/// [duration], or none when the device reduces motion.
Duration motion(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

/// Keeps a screen's content inside the safe area and, on tablets and in
/// landscape, no wider than is comfortable to read.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child});

  static const maxWidth = 640.0;

  /// The side space that lines content up with a [PageBody] on pages whose
  /// bars or sheets reach the screen's edges.
  static EdgeInsets gutters(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    final room = MediaQuery.sizeOf(context).width - insets.horizontal;
    final side = max(0.0, (room - maxWidth) / 2) + 24;
    // A camera cutout takes room from one side only.
    return EdgeInsets.only(
      left: insets.left + side,
      right: insets.right + side,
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
    // Already large, and a title such as "Pengaturan" must fit on one line.
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.6,
      child: Text(
        text,
        locale: const Locale('ja'),
        style: Theme.of(context).textTheme.headlineMedium,
      ),
    ),
  );
}
