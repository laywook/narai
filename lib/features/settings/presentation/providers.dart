import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../domain/settings.dart';

/// App settings, defaulting when no repository is wired (previews and widget
/// tests without a database).
final appSettingsProvider = FutureProvider<AppSettings>((ref) async {
  try {
    return await ref.watch(settingsRepositoryProvider).load();
  } catch (_) {
    return const AppSettings();
  }
});

/// The font family for study words: the chosen one, or null for the system
/// font until the download brings it.
final questionFamilyProvider = Provider<String?>((ref) {
  final font = ref.watch(questionFontControllerProvider);
  font.addListener(ref.invalidateSelf);
  ref.onDispose(() => font.removeListener(ref.invalidateSelf));
  final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
  return font.familyFor(settings.questionFont);
});
