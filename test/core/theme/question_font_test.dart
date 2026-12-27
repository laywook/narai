import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/theme/question_font.dart';
import 'package:narai/features/settings/domain/settings.dart';
import 'package:narai/features/settings/presentation/providers.dart';

void main() {
  test('every bundled font file is on disk with its licence', () async {
    final pubspec = await File('pubspec.yaml').readAsString();
    final paths = RegExp(r'assets/fonts/[\w-]+\.(ttf|txt)')
        .allMatches(pubspec)
        .map((match) => match[0]!)
        .toSet();
    final onDisk = {
      for (final file in Directory('assets/fonts').listSync())
        if (!file.path.endsWith('.md')) file.path,
    };

    expect(paths, onDisk);
    expect(pubspec, contains('family: $textbookFontFamily\n'));
  });

  test('the system font is used until Mincho is downloaded', () async {
    final directory = await Directory.systemTemp.createTemp('seikai_font');
    addTearDown(() => directory.delete(recursive: true));
    final controller = QuestionFontController();
    addTearDown(controller.dispose);

    await controller.loadFromDirectory(directory);

    expect(controller.minchoLoaded, isFalse);
    expect(controller.familyFor(QuestionFont.mincho), isNull);
    expect(controller.familyFor(QuestionFont.gothic), isNull);
    expect(controller.familyFor(QuestionFont.textbook), textbookFontFamily);
  });

  test('a broken font file falls back without throwing', () async {
    final directory = await Directory.systemTemp.createTemp('seikai_font');
    addTearDown(() => directory.delete(recursive: true));
    await File('${directory.path}/$questionFontFileName')
        .writeAsBytes([1, 2, 3]);
    final controller = QuestionFontController();
    addTearDown(controller.dispose);

    await controller.loadFromDirectory(directory);

    expect(controller.minchoLoaded, isFalse);
    expect(controller.familyFor(QuestionFont.mincho), isNull);
  });

  test('study words change font once Mincho is downloaded', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final controller = QuestionFontController();
    addTearDown(controller.dispose);
    final container = ProviderContainer(
      overrides: [questionFontControllerProvider.overrideWithValue(controller)],
    );
    addTearDown(container.dispose);
    final families = <String?>[];
    container.listen(
      questionFamilyProvider,
      (_, family) => families.add(family),
      fireImmediately: true,
    );

    await controller.loadFile(
      File('assets/fonts/ZenOldMincho-Regular-Intro.ttf'),
    );
    await container.pump();
    expect(families, [null, minchoFontFamily]);
  });
}
