import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/question_font.dart';
import '../../note/domain/face.dart';

/// Text this large needs room of its own, so rows stack instead of squeezing.
bool usesLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 13;

/// [duration], or none when the device reduces motion.
Duration motion(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

/// The space [text] takes in [style] when it may be [maxWidth] wide.
Size measureText(
  BuildContext context,
  String text,
  TextStyle style, {
  double maxWidth = double.infinity,
  TextScaler? textScaler,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: DefaultTextStyle.of(context).style.merge(style),
    ),
    textDirection: Directionality.of(context),
    textScaler: textScaler ?? MediaQuery.textScalerOf(context),
    locale: style.locale,
  )..layout(maxWidth: maxWidth);
  final size = Size(
    painter.width.ceilToDouble(),
    painter.height.ceilToDouble(),
  );
  painter.dispose();
  return size;
}

/// "3,2": tenths of a second with the language's decimal mark.
String secondsText(BuildContext context, int milliseconds) => NumberFormat(
  '0.0',
  AppLocalizations.of(context).localeName,
).format(milliseconds / 1000);

/// One Face in a list of results. Japanese gets the question font [family] and
/// one line that shrinks to fit; a Gloss wraps.
class FaceText extends StatelessWidget {
  const FaceText(
    this.text, {
    super.key,
    required this.face,
    required this.family,
    required this.size,
    this.glossSize = 17,
    this.color,
    this.struck = false,
  });

  final String text;
  final Face face;
  final String? family;
  final double size;
  final double glossSize;
  final Color? color;
  final bool struck;

  @override
  Widget build(BuildContext context) {
    final japanese = face != Face.gloss;
    final style = japanese
        ? studyTextStyle(family, size: size, line: size * 1.3, color: color)
        : Theme.of(context).textTheme.bodyLarge!
              .copyWith(fontSize: glossSize, color: color);
    final label = Text(
      text,
      maxLines: japanese ? 1 : null,
      style: struck
          ? style.copyWith(
              decoration: TextDecoration.lineThrough,
              decorationColor: color,
              decorationThickness: 1.5,
            )
          : style,
    );
    return japanese
        ? FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: label,
          )
        : label;
  }
}
