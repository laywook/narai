import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// The icon's 習 seal, pressed onto a finished session. Decorative: the text
/// beside it already says the session is over.
class HankoStamp extends StatelessWidget {
  const HankoStamp({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        curve: Curves.easeIn,
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: Transform.scale(scale: 1.5 - 0.5 * value, child: child),
        ),
        child: Transform.rotate(
          angle: -0.12,
          child: Container(
            width: size,
            height: size,
            padding: EdgeInsets.all(size * 0.055),
            decoration: BoxDecoration(
              color: colors.sheet,
              borderRadius: BorderRadius.circular(size * 0.13),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: colors.onSheet, width: size * 0.02),
                borderRadius: BorderRadius.circular(size * 0.09),
              ),
              child: Center(
                child: Text(
                  '習',
                  locale: const Locale('ja'),
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    // Bundled with this one character, already bold.
                    fontFamily: 'BIZUDMinchoSeal',
                    fontSize: size * 0.64,
                    height: 1,
                    color: colors.onSheet,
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
