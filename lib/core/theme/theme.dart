import 'package:material_ui/material_ui.dart';

/// Bundled for Latin letters only; Japanese text falls back to its own font.
const uiFontFamily = 'ZenKakuGothicNew';

/// The red pen and the red sheet a learner covers answers with. Red covers an
/// answer, marks one, or warns before deleting; ordinary buttons are never red.
/// It also marks the Grade "again"; the other Grades have colours of their own.
@immutable
class NaraiColors extends ThemeExtension<NaraiColors> {
  const NaraiColors({
    required this.pen,
    required this.sheet,
    required this.onSheet,
    required this.gradeHard,
    required this.gradeGood,
    required this.gradeEasy,
  });

  /// Answers and pen marks, readable as text on the page.
  final Color pen;

  /// The sheet that covers answers, and the 習 seal.
  final Color sheet;
  final Color onSheet;

  /// Behind a Grade's label, which takes the page's colour. "Again" uses [pen].
  final Color gradeHard;
  final Color gradeGood;
  final Color gradeEasy;

  static const light = NaraiColors(
    pen: Color(0xFF9A3F40),
    sheet: Color(0xFF9A3F40),
    onSheet: Color(0xFFFFFFFF),
    gradeHard: Color(0xFF7A4F00),
    gradeGood: Color(0xFF1B6E3A),
    gradeEasy: Color(0xFF005A8C),
  );

  static const dark = NaraiColors(
    pen: Color(0xFFDD7D79),
    sheet: Color(0xFF9A3F40),
    onSheet: Color(0xFFFFFFFF),
    gradeHard: Color(0xFFF2C46B),
    gradeGood: Color(0xFF7FD99B),
    gradeEasy: Color(0xFF8FD3FF),
  );

  @override
  NaraiColors copyWith({
    Color? pen,
    Color? sheet,
    Color? onSheet,
    Color? gradeHard,
    Color? gradeGood,
    Color? gradeEasy,
  }) => NaraiColors(
    pen: pen ?? this.pen,
    sheet: sheet ?? this.sheet,
    onSheet: onSheet ?? this.onSheet,
    gradeHard: gradeHard ?? this.gradeHard,
    gradeGood: gradeGood ?? this.gradeGood,
    gradeEasy: gradeEasy ?? this.gradeEasy,
  );

  @override
  NaraiColors lerp(ThemeExtension<NaraiColors>? other, double t) {
    if (other is! NaraiColors) return this;
    return NaraiColors(
      pen: Color.lerp(pen, other.pen, t)!,
      sheet: Color.lerp(sheet, other.sheet, t)!,
      onSheet: Color.lerp(onSheet, other.onSheet, t)!,
      gradeHard: Color.lerp(gradeHard, other.gradeHard, t)!,
      gradeGood: Color.lerp(gradeGood, other.gradeGood, t)!,
      gradeEasy: Color.lerp(gradeEasy, other.gradeEasy, t)!,
    );
  }
}

extension NaraiThemeX on BuildContext {
  NaraiColors get semanticColors =>
      Theme.of(this).extension<NaraiColors>() ?? NaraiColors.light;
}

ThemeData naraiLightTheme() => _theme(Brightness.light);

ThemeData naraiDarkTheme() => _theme(Brightness.dark);

/// One flat page colour: every surface container defaults to [ColorScheme.surface],
/// so lines, not fills, separate things.
ColorScheme _colorScheme(Brightness brightness) =>
    brightness == Brightness.light
    ? const ColorScheme(
        brightness: Brightness.light,
        primary: Color(0xFF1E2A5A),
        onPrimary: Color(0xFFFFFFFF),
        secondary: Color(0xFF1E2A5A),
        onSecondary: Color(0xFFFFFFFF),
        error: Color(0xFF9A3F40),
        onError: Color(0xFFFFFFFF),
        surface: Color(0xFFFFFFFF),
        onSurface: Color(0xFF141B3C),
        onSurfaceVariant: Color(0xFF5A5F76),
        outline: Color(0xFF6B7089),
        outlineVariant: Color(0xFFDDDFE6),
        inverseSurface: Color(0xFF141B3C),
        onInverseSurface: Color(0xFFFFFFFF),
        inversePrimary: Color(0xFFE9E6DE),
        surfaceTint: Colors.transparent,
      )
    : const ColorScheme(
        brightness: Brightness.dark,
        primary: Color(0xFFE9E6DE),
        onPrimary: Color(0xFF12183A),
        secondary: Color(0xFFE9E6DE),
        onSecondary: Color(0xFF12183A),
        error: Color(0xFFDD7D79),
        onError: Color(0xFF12183A),
        surface: Color(0xFF12183A),
        onSurface: Color(0xFFE9E7EE),
        onSurfaceVariant: Color(0xFFAEB3C9),
        outline: Color(0xFF6E7494),
        outlineVariant: Color(0xFF363C5E),
        inverseSurface: Color(0xFFE9E7EE),
        onInverseSurface: Color(0xFF12183A),
        inversePrimary: Color(0xFF1E2A5A),
        surfaceTint: Colors.transparent,
      );

TextTheme _textTheme(TextTheme base) {
  TextStyle? style(TextStyle? from, double size, double line, bool bold) =>
      from?.copyWith(
        fontSize: size,
        height: line / size,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        letterSpacing: 0,
      );
  return base.copyWith(
    displayLarge: style(base.displayLarge, 58, 67, false),
    headlineMedium: style(base.headlineMedium, 34, 42, true),
    headlineSmall: style(base.headlineSmall, 25, 32, true),
    titleLarge: style(base.titleLarge, 23, 31, true),
    titleMedium: style(base.titleMedium, 19, 26, true),
    titleSmall: style(base.titleSmall, 17, 24, true),
    bodyLarge: style(base.bodyLarge, 17, 25, false),
    bodyMedium: style(base.bodyMedium, 15, 22, false),
    bodySmall: style(base.bodySmall, 14, 20, false),
    labelLarge: style(base.labelLarge, 17, 24, true),
    labelMedium: style(base.labelMedium, 14, 20, false),
    labelSmall: style(base.labelSmall, 13, 17, false),
  );
}

ThemeData _theme(Brightness brightness) {
  final scheme = _colorScheme(brightness);
  final disabled = brightness == Brightness.light
      ? const Color(0xFF6B7089)
      : const Color(0xFF7F86A3);
  final base = ThemeData(
    colorScheme: scheme,
    disabledColor: disabled,
    fontFamily: uiFontFamily,
  );
  final textTheme = _textTheme(base.textTheme);
  const square = RoundedRectangleBorder();
  // Menus and dialogs share the page's colour, so a line sets them apart.
  final outlined = RoundedRectangleBorder(
    side: BorderSide(color: scheme.outline),
  );
  UnderlineInputBorder underline(Color color, [double width = 1]) =>
      UnderlineInputBorder(
        borderSide: BorderSide(color: color, width: width),
      );

  return base.copyWith(
    textTheme: textTheme,
    extensions: [
      brightness == Brightness.dark ? NaraiColors.dark : NaraiColors.light,
    ],
    appBarTheme: AppBarThemeData(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: textTheme.titleMedium?.copyWith(color: scheme.onSurface),
      iconTheme: IconThemeData(color: scheme.onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: Border(top: BorderSide(color: scheme.outlineVariant)),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      border: underline(scheme.outline),
      enabledBorder: underline(scheme.outline),
      focusedBorder: underline(scheme.onSurface, 2),
      errorBorder: underline(scheme.error),
      focusedErrorBorder: underline(scheme.error, 2),
      disabledBorder: underline(scheme.outlineVariant),
      labelStyle: textTheme.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      floatingLabelStyle: textTheme.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      helperStyle: textTheme.bodySmall?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      hintStyle: textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        disabledBackgroundColor: Colors.transparent,
        disabledForegroundColor: disabled,
        shape: square,
        textStyle: textTheme.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        foregroundColor: scheme.onSurface,
        disabledForegroundColor: disabled,
        shape: square,
        side: BorderSide(color: scheme.outline),
        textStyle: textTheme.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        foregroundColor: scheme.onSurface,
        disabledForegroundColor: disabled,
        shape: square,
        textStyle: textTheme.labelLarge,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: square,
      extendedTextStyle: textTheme.labelLarge,
    ),
    popupMenuTheme: PopupMenuThemeData(
      elevation: 0,
      shape: outlined,
      labelTextStyle: WidgetStatePropertyAll(
        textTheme.bodyLarge?.copyWith(color: scheme.onSurface),
      ),
    ),
    dialogTheme: DialogThemeData(
      elevation: 0,
      shape: outlined,
      titleTextStyle: textTheme.headlineSmall?.copyWith(
        color: scheme.onSurface,
      ),
      contentTextStyle: textTheme.bodyLarge?.copyWith(color: scheme.onSurface),
    ),
    timePickerTheme: TimePickerThemeData(
      elevation: 0,
      shape: outlined,
      hourMinuteShape: square,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: scheme.onInverseSurface,
      ),
      shape: square,
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 1,
      space: 24,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.onSurface,
      linearTrackColor: scheme.outlineVariant,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.onSurfaceVariant,
      textColor: scheme.onSurface,
      titleTextStyle: textTheme.bodyLarge,
      subtitleTextStyle: textTheme.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    ),
  );
}
