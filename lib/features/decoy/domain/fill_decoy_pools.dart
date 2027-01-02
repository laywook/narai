import '../../dictionary/domain/dictionary.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import '../../note/domain/gloss.dart';
import 'decoy_guard.dart';
import 'decoy_pool.dart';
import 'decoy_validator.dart';
import 'generation_job.dart';
import 'kanji_look_alikes.dart';
import 'reading_mutator.dart';
import 'repositories.dart';

/// Fills Decoy Pools without an LLM and refills them when a Decoy is reported.
/// Reading and kanji pools are deterministic; gloss pools use the user's own
/// Decoys and other Entries in the same Deck, Gloss Language and part of speech.
class FillDecoyPools {
  const FillDecoyPools({
    required this.decoys,
    required this.readings,
    this.mutator = const ReadingMutator(),
    this.validator = const DecoyValidator(),
  });

  final DecoyRepository decoys;
  final ReadingSource readings;
  final ReadingMutator mutator;
  final DecoyValidator validator;

  static const promptVersion = 'fallback-v1';

  /// [regenerate] replaces ready pools, but keeps one it cannot refill with
  /// three Decoys unless [entryChanged] made its Decoys outdated. Decoys the
  /// user typed stay unless [replaceManual] is set.
  ///
  /// The Decoys in [avoid], and those a regenerated pool holds, come back only
  /// when nothing else completes the pool.
  ///
  /// Meaning Decoys come from [deckEntries], or the Deck is loaded for them.
  Future<void> forEntry(
    Entry entry, {
    required int deckId,
    Iterable<Face>? answerFaces,
    DateTime? now,
    bool regenerate = false,
    bool entryChanged = false,
    bool replaceManual = false,
    List<String> avoid = const [],
    int? expectedGeneration,
    List<Entry>? deckEntries,
  }) async {
    final at = now ?? DateTime.now();
    final generation = expectedGeneration ?? decoys.dataGeneration;
    final faces = (answerFaces ?? await decoys.answerFacesFor(entry.id))
        .toSet();
    var attempted = false;
    var failed = false;

    for (final face in faces) {
      if (decoys.dataGeneration != generation) return;
      try {
        final pool = await decoys.poolFor(entry.id, face);
        if (!regenerate && pool?.isReady == true) continue;
        attempted = true;

        final attempt = await _attempt(
          entry,
          deckId,
          face,
          pool: pool,
          regenerate: regenerate,
          entryChanged: entryChanged,
          replaceManual: replaceManual,
          avoid: avoid,
          deckEntries: deckEntries,
        );
        if (attempt.decoys.length < 3 &&
            !entryChanged &&
            pool != null &&
            pool.isReady) {
          if (pool.source == DecoySources.llm ||
              replaceManual && pool.source == DecoySources.manual) {
            // Only fallback pools are upgraded, so relabel the kept Decoys to
            // let the LLM replace them.
            await _save(
              entry,
              face,
              _Attempt(pool.decoys, DecoySources.fallback),
              pool: pool,
              now: at,
              expectedGeneration: generation,
            );
          }
          continue;
        }
        await _save(
          entry,
          face,
          attempt,
          pool: pool,
          now: at,
          expectedGeneration: generation,
        );
      } catch (_) {
        failed = true;
        final pool = await decoys.poolFor(entry.id, face);
        if (!entryChanged && pool?.isReady == true) continue;
        await decoys.savePool(
          entryId: entry.id,
          answerFace: face,
          lang: _lang(entry, face),
          decoys: pool?.decoys ?? const [],
          status: DecoyPoolStatus.failed,
          source: pool?.source ?? DecoySources.fallback,
          promptVersion: promptVersion,
          now: at,
          expectedGeneration: generation,
        );
      }
    }

    await _updateJob(
      entry.id,
      at,
      faces: faces,
      attempted: attempted,
      failed: failed,
      // An edit regenerates too, but only for the Answer Faces it changed.
      regenerated: regenerate && !entryChanged,
      changed: entryChanged ? faces : const {},
      expectedGeneration: generation,
    );
  }

  /// Re-runs a job that failed or is due after backoff. Best effort: startup
  /// must not fail because a pool retry did.
  Future<void> retryDue(DateTime now) => _retry(now);

  /// Fills the unfinished pools in [deckId], waiting jobs included: the Cards
  /// of a new question type stay hidden until their pools are ready.
  Future<void> fillDeck(int deckId, DateTime now) async {
    final generation = decoys.dataGeneration;
    for (final entry in await decoys.entriesInDeck(deckId)) {
      if (decoys.dataGeneration != generation) return;
      try {
        await forEntry(
          entry,
          deckId: deckId,
          now: now,
          expectedGeneration: generation,
        );
      } catch (_) {
        // One Entry must not keep the others' Cards hidden.
      }
    }
  }

  /// Retries only the unfinished meaning pools in [deckId]: the ones a new
  /// Entry's Gloss can complete.
  Future<void> retryMeanings(int deckId, DateTime now) =>
      _retry(now, meaningsIn: deckId);

  Future<void> _retry(DateTime now, {int? meaningsIn}) async {
    final generation = decoys.dataGeneration;
    for (final job in await decoys.dueJobs(now)) {
      if (decoys.dataGeneration != generation) return;
      if (meaningsIn != null && !job.faces.contains(Face.gloss)) continue;
      try {
        final context = await decoys.entryContext(job.entryId);
        if (context == null) continue;
        if (meaningsIn != null && context.deckId != meaningsIn) continue;
        await forEntry(
          context.entry,
          deckId: context.deckId,
          answerFaces: meaningsIn == null ? job.faces : const [Face.gloss],
          now: now,
          expectedGeneration: generation,
        );
      } catch (_) {
        // The job keeps its status and is retried on the next launch.
      }
    }
  }

  /// Explicit regeneration of every Entry in a Deck. Review history is left
  /// untouched; manual pools are preserved. False when an Entry is still short
  /// of Decoys.
  Future<bool> regenerateDeck(int deckId, DateTime now) async {
    final generation = decoys.dataGeneration;
    var complete = true;
    final deckEntries = await decoys.entriesInDeck(deckId);
    for (final entry in deckEntries) {
      if (decoys.dataGeneration != generation) return complete;
      await forEntry(
        entry,
        deckId: deckId,
        now: now,
        regenerate: true,
        expectedGeneration: generation,
        deckEntries: deckEntries,
      );
      for (final face in await decoys.answerFacesFor(entry.id)) {
        final pool = await decoys.poolFor(entry.id, face);
        if (pool?.isReady != true) complete = false;
      }
    }
    return complete;
  }

  Future<void> reportBad({
    required Entry entry,
    required int deckId,
    required Face answerFace,
    required String item,
    DateTime? now,
  }) async {
    final at = now ?? DateTime.now();
    final pool = await decoys.poolFor(entry.id, answerFace);
    if (pool == null) return;
    await decoys.report(pool.id, item, at);
    try {
      final attempt = await _attempt(
        entry,
        deckId,
        answerFace,
        pool: pool,
        regenerate: false,
      );
      await _save(entry, answerFace, attempt, pool: pool, now: at);
    } catch (_) {
      await decoys.savePool(
        entryId: entry.id,
        answerFace: answerFace,
        lang: _lang(entry, answerFace),
        decoys: pool.decoys.where((value) => value != item).toList(),
        status: DecoyPoolStatus.failed,
        source: pool.source,
        promptVersion: promptVersion,
        now: at,
      );
      await _updateJob(
        entry.id,
        at,
        faces: {answerFace},
        changed: {answerFace},
        failed: true,
      );
      rethrow;
    }
    await _updateJob(
      entry.id,
      at,
      faces: {answerFace},
      changed: {answerFace},
      failed: false,
    );
  }

  Future<_Attempt> _attempt(
    Entry entry,
    int deckId,
    Face face, {
    required DecoyPool? pool,
    required bool regenerate,
    bool entryChanged = false,
    bool replaceManual = false,
    List<String> avoid = const [],
    List<Entry>? deckEntries,
  }) async {
    final reported = pool == null
        ? const <String>[]
        : await decoys.reportedItems(pool.id);
    final forbidden = <String>{...reported};
    final guard = DecoyGuard(readings);
    final manual = !replaceManual && pool?.source == DecoySources.manual;
    final seeds = regenerate && !manual
        ? const <String>[]
        : (pool?.decoys ?? const []);
    final avoided = {
      ...avoid,
      if (regenerate && !entryChanged) ...?pool?.decoys,
    };
    // A changed Entry may have made an avoided Decoy a right answer.
    final lastResort = entryChanged ? const <String>{} : avoided;
    List<String> ordered(Iterable<String> generated) => [
      ...seeds,
      ...generated.where((item) => !avoided.contains(item)),
      ...lastResort,
    ];
    // Without a dictionary nothing new can be checked, so keep what is there.
    List<String> unchecked() => [
      for (final item in {...seeds, ...lastResort})
        if (!reported.contains(item)) item,
    ];

    // Without a typed Decoy left, the pool is an ordinary local one that the
    // LLM may upgrade.
    _Attempt attempt(List<String> items, String local) => _Attempt(
      items,
      manual && items.any(seeds.contains) ? DecoySources.manual : local,
    );

    switch (face) {
      case Face.reading:
        final otherReadings = await guard.forbiddenFor(entry, face);
        if (otherReadings == null) {
          return attempt(unchecked(), DecoySources.deterministic);
        }
        forbidden.addAll(otherReadings);
        return attempt(
          validator.valid(
            face: face,
            answer: entry.reading,
            candidates: ordered(mutator.mutate(entry.reading)),
            forbidden: forbidden,
          ),
          DecoySources.deterministic,
        );

      case Face.kanji:
        final generated = kanjiCandidates(entry.kanji);
        final source = generated.isEmpty
            ? DecoySources.fallback
            : DecoySources.dictionary;
        final homophones = await guard.forbiddenFor(entry, face);
        if (homophones == null) {
          return attempt(unchecked(), source);
        }
        forbidden.addAll(homophones);
        final items = <String>[];
        for (final (candidates, requireKanjiShape) in [
          (seeds, false),
          (generated.where((item) => !avoided.contains(item)), true),
          (lastResort, false),
        ]) {
          if (items.length == 3) break;
          items.addAll(
            validator.valid(
              face: face,
              answer: entry.kanji,
              candidates: candidates,
              forbidden: [...forbidden, ...items],
              limit: 3 - items.length,
              requireKanjiShape: requireKanjiShape,
            ),
          );
        }
        return attempt(items, source);

      case Face.gloss:
        final others = deckEntries ?? await decoys.entriesInDeck(deckId);
        // Glosses with more meanings than the answer are dropped below.
        final candidates = ordered(
          mostSensesFirst([
            for (final other in others)
              if (other.id != entry.id &&
                  other.reading != entry.reading &&
                  other.kanji != entry.kanji &&
                  _sharesPartOfSpeech(entry, other))
                other.gloss,
          ]),
        );
        final items = validator.valid(
          face: face,
          answer: entry.gloss,
          candidates: candidates,
          forbidden: forbidden,
        );
        return attempt(items, DecoySources.fallback);
    }
  }

  Future<void> _save(
    Entry entry,
    Face face,
    _Attempt attempt, {
    required DecoyPool? pool,
    required DateTime now,
    int? expectedGeneration,
  }) => decoys.savePool(
    entryId: entry.id,
    answerFace: face,
    lang: _lang(entry, face),
    decoys: attempt.decoys,
    status: attempt.decoys.length == 3
        ? DecoyPoolStatus.ready
        : DecoyPoolStatus.pending,
    source: attempt.source,
    promptVersion: promptVersion,
    now: now,
    // A manual edit or LLM upgrade saved meanwhile wins over this attempt.
    replaceSource: pool?.source,
    expectedGeneration: expectedGeneration,
  );

  /// A waiting job keeps its retry time, attempts and Answer Faces unless the
  /// Deck, Entry or pool was [regenerated], or one of its faces is [changed].
  Future<void> _updateJob(
    int entryId,
    DateTime now, {
    required Set<Face> faces,
    required bool failed,
    bool attempted = true,
    bool regenerated = false,
    Set<Face> changed = const {},
    int? expectedGeneration,
  }) async {
    if (expectedGeneration != null &&
        decoys.dataGeneration != expectedGeneration) {
      return;
    }
    final job = await decoys.jobFor(entryId);
    if (expectedGeneration != null &&
        decoys.dataGeneration != expectedGeneration) {
      return;
    }
    final tracked = {...(job?.faces ?? const <Face>[]), ...faces};
    final pending = <Face>[];
    final upgradeable = <Face>{};
    for (final face in tracked) {
      final pool = await decoys.poolFor(entryId, face);
      if (pool?.isReady != true) pending.add(face);
      if (pool != null && DecoySources.isUpgradeable(pool.source, face)) {
        upgradeable.add(face);
      }
    }
    if (expectedGeneration != null &&
        decoys.dataGeneration != expectedGeneration) {
      return;
    }
    if (job == null) {
      if (pending.isNotEmpty) {
        await decoys.enqueueJob(
          entryId,
          pending,
          expectedGeneration: expectedGeneration,
        );
      }
      return;
    }
    // Nothing was filled here, so the job is backing off after a failed LLM
    // upgrade. Resetting it would pay for the same failure at every app start.
    if (!attempted &&
        job.attempts > 0 &&
        (pending.isNotEmpty || upgradeable.isNotEmpty)) {
      return;
    }
    final waiting =
        job.attempts > 0 &&
        !regenerated &&
        // A Reading never goes to the AI, so its pool is never what waits for it.
        !job.faces.any(
          (face) => face != Face.reading && changed.contains(face),
        );
    if (waiting) {
      // A usable pool still waits for its upgrade.
      pending.addAll(
        job.faces.where(
          (face) => upgradeable.contains(face) && !pending.contains(face),
        ),
      );
    }
    if (pending.isEmpty) {
      await decoys.updateJob(
        id: job.id,
        faces: const [],
        status: 'done',
        attempts: 0,
        expectedGeneration: expectedGeneration,
      );
      return;
    }

    final attempts = failed ? job.attempts + 1 : job.attempts;
    await decoys.updateJob(
      id: job.id,
      faces: pending,
      status: failed ? generationRetryStatus(attempts) : 'pending',
      attempts: attempts,
      nextRetryAt: failed
          ? now.add(generationRetryDelay(attempts))
          : (waiting ? job.nextRetryAt : null),
      expectedGeneration: expectedGeneration,
    );
  }

  static String _lang(Entry entry, Face face) =>
      face == Face.gloss ? entry.glossLanguage.name : '';

  static bool _sharesPartOfSpeech(Entry a, Entry b) {
    if (a.partOfSpeech.isEmpty && b.partOfSpeech.isEmpty) return true;
    if (a.partOfSpeech.isEmpty || b.partOfSpeech.isEmpty) return false;
    return a.partOfSpeech.any(b.partOfSpeech.contains);
  }
}

class _Attempt {
  const _Attempt(this.decoys, this.source);

  final List<String> decoys;
  final String source;
}
