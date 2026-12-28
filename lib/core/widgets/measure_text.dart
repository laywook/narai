import 'package:material_ui/material_ui.dart';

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

/// [text] with every pair such as "apa-apa" on one line while it fits
/// [maxWidth]. A longer one breaks at its hyphen.
String keepPairs(
  BuildContext context,
  String text,
  TextStyle style, {
  required double maxWidth,
  TextScaler? textScaler,
}) => [
  for (final word in text.split(' '))
    if (word.contains('-') &&
        measureText(context, word, style, textScaler: textScaler).width <=
            maxWidth)
      word.replaceAll('-', '-\u2060')
    else
      word,
].join(' ');

/// Whether [text] wraps in [maxWidth] without splitting a word.
bool keepsWords(
  BuildContext context,
  String text,
  TextStyle style, {
  required double maxWidth,
  TextScaler? textScaler,
}) => text
    .split(' ')
    .every(
      (word) =>
          measureText(context, word, style, textScaler: textScaler).width <=
          maxWidth,
    );

/// [text], its pairs kept, and the first of [sizes] at which none of its words
/// splits within [maxWidth].
(String, double) wholeWords(
  BuildContext context,
  String text,
  TextStyle style, {
  required List<double> sizes,
  required double maxWidth,
}) {
  TextStyle sized(double size) => style.copyWith(fontSize: size);
  final parts = text.replaceAll('-', '- ');
  final size = sizes.firstWhere(
    (size) => keepsWords(context, parts, sized(size), maxWidth: maxWidth),
    orElse: () => sizes.last,
  );
  return (keepPairs(context, text, sized(size), maxWidth: maxWidth), size);
}

/// [word] on two lines, neither starting with a character that belongs to the
/// one before, such as ー.
String breakWord(String word) {
  var at = (word.length / 2).ceil();
  while (at > 1 && _neverFirst.contains(word[at])) {
    at--;
  }
  return '${word.substring(0, at)}\n${word.substring(at)}';
}

const _neverFirst = 'ーぁぃぅぇぉっゃゅょゎァィゥェォッャュョヮヵヶ々、。・！？）」』';
