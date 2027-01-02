import 'dart:math';

import '../../decoy/domain/decoy_set.dart';
import '../../note/domain/card.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import '../../settings/domain/settings.dart';
import 'repositories.dart';
import 'study_day.dart';

/// A Card ready to present, with its one correct option and three Decoys.
class SessionCard {
  SessionCard({
    required this.card,
    required this.entry,
    required this.decoySet,
    this.repeat = false,
    Random? random,
  }) : options = ([entry.valueFor(card.answerFace), ...decoySet.decoys])
         ..shuffle(random);

  final Card card;
  final Entry entry;
  final DecoySet decoySet;

  /// Shown again at the end of the Round that got it wrong.
  final bool repeat;
  final List<String> options;

  String get prompt => entry.valueFor(card.promptFace);
  String get answer => entry.valueFor(card.answerFace);
}

class BuildSession {
  const BuildSession(this.study);

  final StudyRepository study;

  /// A random presentable Card due in the study day of [now], passing over
  /// suspended and locked Cards. [skip] holds Cards already presented in the
  /// current Round; [only] limits the choice to that session's Cards. With
  /// [reviewedTodayOnly], Cards not yet reviewed in that study day are passed
  /// over too.
  Future<SessionCard?> call(
    DateTime now, {
    int? deckId,
    AppSettings settings = const AppSettings(),
    Set<int> skip = const {},
    Set<int>? only,
    bool reviewedTodayOnly = false,
  }) async {
    final dayStart = studyDayStart(now, settings.dayBoundaryHour);
    final cardsByEntry = <int, List<Card>>{};
    final cards = await study.dueCards(
      studyDayEnd(now, settings.dayBoundaryHour),
      deckId: deckId,
      shuffled: true,
    );

    for (final card in cards) {
      if (skip.contains(card.id)) continue;
      if (only != null && !only.contains(card.id)) continue;
      if (reviewedTodayOnly && !card.reviewedSince(dayStart)) continue;
      if (!await _unlocked(
        card,
        settings.unlockStability,
        cardsByEntry: cardsByEntry,
      )) {
        continue;
      }

      final entry = await study.entryById(card.entryId);
      final decoySet = await study.decoySetFor(card.entryId, card.answerFace);
      if (entry == null || decoySet == null) {
        throw StateError('Card ${card.id} is missing its Entry or Decoy Set');
      }

      return SessionCard(card: card, entry: entry, decoySet: decoySet);
    }
    return null;
  }

  /// The ids of the Cards [call] could still present, without building them.
  /// [newEntryLimit] caps how many never-reviewed Entries are included, in due
  /// order or, when [shuffled], at random. [cardLimit] caps the Cards not yet
  /// reviewed in the study day of [now]; the others, such as wrong ones, always
  /// stay available.
  Future<Set<int>> available(
    DateTime now, {
    int? deckId,
    AppSettings settings = const AppSettings(),
    Set<int> skip = const {},
    Set<int>? only,
    int? newEntryLimit,
    int? cardLimit,
    bool shuffled = false,
  }) async {
    final cards = await study.dueCards(
      studyDayEnd(now, settings.dayBoundaryHour),
      deckId: deckId,
      shuffled: shuffled,
    );
    final cardsByEntry = <int, List<Card>>{};
    final reviewedByEntry = <int, bool>{};
    final dayStart = studyDayStart(now, settings.dayBoundaryHour);
    var notReviewedToday = 0;
    final newEntries = <int>{};
    final available = <int>{};
    for (final card in cards) {
      if (skip.contains(card.id)) continue;
      if (only != null && !only.contains(card.id)) continue;
      final usesLimit = !card.reviewedSince(dayStart);
      if (usesLimit && cardLimit != null && notReviewedToday >= cardLimit) {
        continue;
      }
      if (await _unlocked(
        card,
        settings.unlockStability,
        cardsByEntry: cardsByEntry,
      )) {
        if (newEntryLimit != null &&
            card.state == CardState.fresh &&
            !await _cachedReview(reviewedByEntry, card.entryId)) {
          if (!newEntries.contains(card.entryId) &&
              newEntries.length >= newEntryLimit) {
            continue;
          }
          newEntries.add(card.entryId);
        }
        available.add(card.id);
        if (usesLimit) notReviewedToday++;
      }
    }
    return available;
  }

  /// Unreviewed Gloss→kanji and Gloss→reading Cards stay hidden until every existing
  /// recognition direction (prompt Face → Gloss) has reached the threshold.
  /// A Deck that enables no recognition direction has no prerequisite to wait
  /// for.
  Future<bool> _unlocked(
    Card card,
    double threshold, {
    required Map<int, List<Card>> cardsByEntry,
  }) async {
    if (card.promptFace != Face.gloss ||
        card.answerFace == Face.gloss ||
        card.state != CardState.fresh) {
      return true;
    }
    final cards = await _cachedCards(cardsByEntry, card.entryId);
    final recognition = cards.where(
      (other) =>
          other.promptFace != Face.gloss && other.answerFace == Face.gloss,
    );
    return recognition.every((other) => (other.stability ?? 0) >= threshold);
  }

  Future<bool> _cachedReview(Map<int, bool> cache, int entryId) async =>
      cache[entryId] ??= await study.hasReviews(entryId);

  Future<List<Card>> _cachedCards(
    Map<int, List<Card>> cache,
    int entryId,
  ) async => cache[entryId] ??= await study.cardsForEntry(entryId);
}
