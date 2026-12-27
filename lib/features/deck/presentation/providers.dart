import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../note/domain/repositories.dart';
import '../../review/domain/session.dart';
import '../../settings/domain/settings.dart';
import '../domain/deck.dart';

Future<AppSettings> _settings(Ref ref) async {
  try {
    return await ref.read(settingsRepositoryProvider).load();
  } catch (_) {
    return const AppSettings();
  }
}

final decksProvider = FutureProvider<List<DeckWithCounts>>(
  (ref) async => ref
      .watch(deckRepositoryProvider)
      .all(DateTime.now(), settings: await _settings(ref)),
);

/// The Cards every Deck together has for today. The daily limits are shared,
/// so this can be less than the sum of the Decks' own counts.
final dueTodayProvider = FutureProvider<int>((ref) async {
  // Counts again whenever the Decks reload.
  await ref.watch(decksProvider.future);
  return eligibleDueCount(
    study: ref.watch(studyRepositoryProvider),
    reviews: ref.watch(reviewRepositoryProvider),
    now: DateTime.now(),
    settings: await _settings(ref),
  );
});

final deckProvider = FutureProvider.family<Deck?, int>(
  (ref, id) => ref.watch(deckRepositoryProvider).byId(id),
);

final entriesProvider = FutureProvider.family<List<EntryWithCards>, int>(
  (ref, deckId) => ref.watch(entryRepositoryProvider).all(deckId),
);
