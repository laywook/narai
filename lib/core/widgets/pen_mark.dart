import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// The teacher's pen: a loop around what is right, a cross over what is wrong,
/// and two lines under a score.
/// It fills its box, and [semanticLabel] says it for screen readers.
class PenMark extends StatelessWidget {
  const PenMark.right({
    super.key,
    this.strokeWidth = 4,
    this.animate = false,
    this.semanticLabel,
  }) : _strokes = _circle;

  const PenMark.wrong({
    super.key,
    this.strokeWidth = 4.5,
    this.animate = false,
    this.semanticLabel,
  }) : _strokes = _cross;

  const PenMark.underline({
    super.key,
    this.strokeWidth = 4,
    this.animate = false,
    this.semanticLabel,
  }) : _strokes = _underline;

  final double strokeWidth;

  /// Draws the mark stroke by stroke, unless the device reduces motion.
  final bool animate;
  final String? semanticLabel;
  final List<Path> Function(Size size) _strokes;

  @override
  Widget build(BuildContext context) => Semantics(
    image: semanticLabel != null,
    label: semanticLabel,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: animate ? 0 : 1, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 340),
      curve: Curves.easeOut,
      builder: (context, progress, _) => CustomPaint(
        size: Size.infinite,
        painter: _PenPainter(
          strokes: _strokes,
          color: context.semanticColors.pen,
          strokeWidth: strokeWidth,
          progress: progress,
        ),
      ),
    ),
  );
}

class _PenPainter extends CustomPainter {
  const _PenPainter({
    required this.strokes,
    required this.color,
    required this.strokeWidth,
    required this.progress,
  });

  final List<Path> Function(Size size) strokes;
  final Color color;
  final double strokeWidth;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    // Keeps the round ends of the stroke inside the box.
    final inner = Size(size.width - strokeWidth, size.height - strokeWidth);
    if (inner.isEmpty) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth
      ..color = color;
    canvas.translate(strokeWidth / 2, strokeWidth / 2);
    final paths = strokes(inner);
    for (final (index, path) in paths.indexed) {
      // Each stroke starts once the one before it has been drawn.
      final drawn = (progress * paths.length - index).clamp(0.0, 1.0);
      if (drawn == 0) continue;
      for (final metric in path.computeMetrics()) {
        canvas.drawPath(metric.extractPath(0, metric.length * drawn), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PenPainter old) =>
      old.strokes != strokes ||
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.progress != progress;
}

/// An open loop whose ends overlap, stretched to any width.
List<Path> _circle(Size size) {
  // Drawn at 182 x 73 in the design.
  double x(double value) => value * size.width / 182;
  double y(double value) => value * size.height / 73;
  return [
    Path()
      ..moveTo(x(101), y(70))
      ..cubicTo(x(51), y(75), x(3), y(63), x(1), y(39))
      ..cubicTo(x(-1), y(15), x(43), y(1), x(94), y(0))
      ..cubicTo(x(145), y(-1), x(183), y(13), x(182), y(37))
      ..cubicTo(x(181), y(62), x(125), y(80), x(56), y(73)),
  ];
}

List<Path> _cross(Size size) {
  // Drawn at 44 x 48 in the design.
  double x(double value) => value * size.width / 44;
  double y(double value) => value * size.height / 48;
  return [
    Path()
      ..moveTo(x(0), y(3))
      ..cubicTo(x(13), y(14), x(28), y(29), x(44), y(46)),
    Path()
      ..moveTo(x(43), y(0))
      ..cubicTo(x(31), y(13), x(16), y(30), x(1), y(48)),
  ];
}

List<Path> _underline(Size size) {
  // Drawn at 142 x 22 in the design.
  double x(double value) => value * size.width / 142;
  double y(double value) => value * size.height / 22;
  return [
    Path()
      ..moveTo(x(4), y(5))
      ..cubicTo(x(48), y(1), x(94), y(1), x(139), y(4)),
    Path()
      ..moveTo(x(12), y(19))
      ..cubicTo(x(50), y(15), x(90), y(15), x(131), y(18)),
  ];
}
