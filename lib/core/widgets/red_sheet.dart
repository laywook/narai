import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// The red plastic sheet laid over an answer: square corners, tilted by about
/// a degree because it was put down by hand.
class RedSheet extends StatelessWidget {
  const RedSheet({super.key, this.degrees = -1.4, this.child});

  final double degrees;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Transform.rotate(
      angle: degrees * pi / 180,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.sheet,
          boxShadow: [
            BoxShadow(
              color: dark ? const Color(0x73030512) : const Color(0x29141B3C),
              offset: const Offset(0, 2),
              blurRadius: 6,
            ),
          ],
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: colors.onSheet),
          child: child ?? const SizedBox.expand(),
        ),
      ),
    );
  }
}
