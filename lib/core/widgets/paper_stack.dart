import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// A card in the main action's colour, with two more fanned out behind it when
/// [stacked], as in the app icon. It sits straight on the page.
class PaperStack extends StatelessWidget {
  const PaperStack({super.key, required this.stacked, required this.child});

  /// Space the cards behind take on every side of the front one.
  static const inset = 10.0;

  final bool stacked;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _PaperStackPainter(
      stacked: stacked,
      paper: Theme.of(context).colorScheme.primary,
    ),
    child: Padding(padding: EdgeInsets.all(stacked ? inset : 0), child: child),
  );
}

class _PaperStackPainter extends CustomPainter {
  const _PaperStackPainter({required this.stacked, required this.paper});

  final bool stacked;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final front = (Offset.zero & size).deflate(stacked ? PaperStack.inset : 0);
    final card = RRect.fromRectAndRadius(
      front,
      Radius.circular(min(20, front.shortestSide * 0.15)),
    );

    void draw(double opacity, double angle) {
      canvas
        ..save()
        ..translate(size.width / 2, size.height / 2)
        ..rotate(angle)
        ..translate(-size.width / 2, -size.height / 2)
        ..drawRRect(card, Paint()..color = paper.withValues(alpha: opacity))
        ..restore();
    }

    if (stacked) {
      // The steepest tilt whose corners stay inside the inset.
      final tilt = 2 * PaperStack.inset / max(size.width, size.height);
      draw(0.2, -tilt);
      draw(0.46, -tilt / 2);
    }
    draw(1, 0);
  }

  @override
  bool shouldRepaint(_PaperStackPainter old) =>
      old.stacked != stacked || old.paper != paper;
}

/// An icon on a small [PaperStack], for screens with nothing else to show.
class PaperIcon extends StatelessWidget {
  const PaperIcon(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 96,
    child: PaperStack(
      stacked: true,
      child: Icon(
        icon,
        size: 32,
        color: Theme.of(context).colorScheme.onPrimary,
      ),
    ),
  );
}
