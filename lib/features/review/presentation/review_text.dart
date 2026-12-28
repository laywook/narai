import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/question_font.dart';
import '../../../core/widgets/measure_text.dart';
import '../../note/domain/face.dart';

/// "3,2": tenths of a second with the language's decimal mark.
String secondsText(BuildContext context, int milliseconds) => NumberFormat(
  '0.0',
  AppLocalizations.of(context).localeName,
).format(milliseconds / 1000);

/// [style] with the line that marks a wrong choice.
TextStyle struckText(TextStyle style) => style.copyWith(
  decoration: TextDecoration.lineThrough,
  decorationColor: style.color,
  decorationThickness: 1.5,
);

/// One Face in a list of results. Japanese gets the question font [family] and
/// one line that shrinks to fit, or two from six characters. A Gloss wraps.
class FaceText extends StatelessWidget {
  const FaceText(
    this.text, {
    super.key,
    required this.face,
    required this.family,
    required this.size,
    this.glossSizes = const [17],
    this.shortGlossSize,
    this.color,
    this.struck = false,
  });

  final String text;
  final Face face;
  final String? family;
  final double size;

  /// The first at which no word of a Gloss splits.
  final List<double> glossSizes;

  /// The size of a Gloss that then fits on one line.
  final double? shortGlossSize;
  final Color? color;
  final bool struck;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final japanese = face != Face.gloss;
      final width = box.maxWidth;
      var style = japanese
          ? studyTextStyle(family, size: size, line: size * 1.3, color: color)
          : Theme.of(context).textTheme.bodyLarge!
                .copyWith(height: 1.35, color: color);
      var shown = text;
      if (japanese) {
        if (text.length >= 6 &&
            measureText(context, text, style).width > width) {
          shown = breakWord(text);
        }
      } else {
        final short = style.copyWith(fontSize: shortGlossSize);
        if (shortGlossSize != null &&
            measureText(context, text, short).width <= width) {
          style = short;
        } else {
          final (whole, size) = wholeWords(
            context,
            text,
            style,
            sizes: glossSizes,
            maxWidth: width,
          );
          shown = whole;
          style = style.copyWith(fontSize: size);
        }
      }
      final label = Text(
        shown,
        semanticsLabel: text,
        style: struck ? struckText(style) : style,
      );
      return japanese
          ? FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: label,
            )
          : label;
    },
  );
}
