import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/theme/theme.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final bright = la > lb ? la : lb;
  final dark = la > lb ? lb : la;
  return (bright + 0.05) / (dark + 0.05);
}

void main() {
  test('light and dark themes both ship as Material 3', () {
    final light = naraiLightTheme();
    final dark = naraiDarkTheme();

    expect(light.useMaterial3, isTrue);
    expect(dark.useMaterial3, isTrue);
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(light.colorScheme.primary, isNot(dark.colorScheme.primary));
  });

  test('dark Mincho uses off-white on dark blue, not white on black', () {
    final dark = naraiDarkTheme();
    expect(dark.colorScheme.surface, isNot(Colors.black));
    expect(dark.colorScheme.onSurface.computeLuminance(), greaterThan(0.7));
    expect(
      _contrast(dark.colorScheme.onSurface, dark.colorScheme.surface),
      greaterThanOrEqualTo(4.5),
    );
  });

  for (final (name, theme) in [
    ('light', naraiLightTheme()),
    ('dark', naraiDarkTheme()),
  ]) {
    test('$name text meets WCAG AA on every colour it sits on', () {
      final scheme = theme.colorScheme;
      final colors = theme.extension<NaraiColors>()!;
      for (final (text, background) in [
        (scheme.onSurface, scheme.surface),
        (scheme.onSurfaceVariant, scheme.surface),
        (theme.disabledColor, scheme.surface),
        (scheme.primary, scheme.surface),
        (colors.pen, scheme.surface),
        (scheme.error, scheme.surface),
        (scheme.onPrimary, scheme.primary),
        (scheme.onSecondary, scheme.secondary),
        (scheme.onError, scheme.error),
        (scheme.onInverseSurface, scheme.inverseSurface),
        (colors.onSheet, colors.sheet),
        (scheme.surface, colors.gradeHard),
        (scheme.surface, colors.gradeGood),
        (scheme.surface, colors.gradeEasy),
      ]) {
        expect(_contrast(text, background), greaterThanOrEqualTo(4.5));
      }
    });

    test('$name surfaces are one flat colour, separated by lines', () {
      final scheme = theme.colorScheme;
      expect(
        {
          theme.scaffoldBackgroundColor,
          scheme.surfaceContainerLowest,
          scheme.surfaceContainerLow,
          scheme.surfaceContainer,
          scheme.surfaceContainerHigh,
          scheme.surfaceContainerHighest,
        },
        {scheme.surface},
      );
      expect(theme.cardTheme.elevation, 0);
      expect(theme.inputDecorationTheme.filled, isFalse);
      expect(theme.inputDecorationTheme.border, isA<UnderlineInputBorder>());
    });
  }
}
