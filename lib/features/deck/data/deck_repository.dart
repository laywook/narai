import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../decoy/data/decoy_repository.dart';
import '../../note/data/entry_repository.dart';
import '../../note/domain/card.dart';
import '../../note/domain/face.dart';
import '../../review/data/review_repository.dart';
import '../../review/data/study_repository.dart';
import '../../review/domain/session.dart';
import '../../settings/domain/settings.dart';
import '../domain/deck.dart';
import '../domain/repositories.dart';

class DriftDeckRepository implements DeckRepository {
  const DriftDeckRepository(this.db);

  final AppDatabase db;

  @override
  Future<Deck> create({
    required String name,
    required GlossLanguage language,
    required DateTime now,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be blank');
    }

    final id = await db
        .into(db.decks)
        .insert(
          DecksCompanion.insert(
            name: trimmed,
            glossLang: language.name,
            enabledDirections: Value(encodeCardDirections(allCardDirections)),
            createdAt: now,
          ),
        );
    return Deck(
      id: id,
      name: trimmed,
      language: language,
      enabledDirections: allCardDirections.toSet(),
      createdAt: now,
    );
  }

  @override
  Future<List<DeckWithCounts>> all(
    DateTime now, {
    AppSettings settings = const AppSettings(),
  }) async {
    final deckRows = await db.select(db.decks).get();
    final entryRows = await db.select(db.entries).get();
    final entriesPerDeck = <int, int>{};
    for (final entry in entryRows) {
      final deckId = entry.deckId;
      if (deckId == null) continue;
      entriesPerDeck.update(deckId, (count) => count + 1, ifAbsent: () => 1);
    }

    final reviews = DriftReviewRepository(db);
    final study = DriftStudyRepository(db);

    return [
      for (final row in deckRows)
        DeckWithCounts(
          deck: _toDeck(row),
          entryCount: entriesPerDeck[row.id] ?? 0,
          dueCount: await eligibleDueCount(
            study: study,
            reviews: reviews,
            now: now,
            settings: settings,
            deckId: row.id,
          ),
          nextWord: await _nextWord(row.id),
        ),
    ];
  }

  /// Cards that cannot come up keep an old due date, so they rank last or one
  /// word would stay in front for good.
  Future<String?> _nextWord(int deckId) async {
    final locked =
        db.cards.state.equals(CardState.fresh.stored) &
        db.cards.promptFace.equals(Face.gloss.name);
    final ready =
        db.cards.suspended.equals(false) & enabledDirection(db) & locked.not();
    final query =
        db.selectOnly(db.entries).join([
            innerJoin(db.decks, db.decks.id.equalsExp(db.entries.deckId)),
            leftOuterJoin(db.cards, db.cards.entryId.equalsExp(db.entries.id)),
          ])
          ..addColumns([db.entries.kanji])
          ..where(db.entries.deckId.equals(deckId))
          ..orderBy([
            // Null, for an Entry without Cards, sorts last too.
            OrderingTerm.desc(ready),
            OrderingTerm.asc(db.cards.due),
            OrderingTerm.asc(db.entries.id),
          ])
          ..limit(1);
    return (await query.getSingleOrNull())?.read(db.entries.kanji);
  }

  @override
  Future<Deck?> byId(int id) async {
    final row = await (db.select(
      db.decks,
    )..where((deck) => deck.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDeck(row);
  }

  @override
  Future<void> delete(int deckId) => db.transaction(() async {
    await deleteEntries(db, (entry) => entry.deckId.equals(deckId));
    await (db.delete(db.decks)..where((deck) => deck.id.equals(deckId))).go();
  });

  @override
  Future<int> saveEnabledDirections(
    int deckId,
    Set<CardDirection> directions,
    DateTime now,
  ) {
    return db.transaction(() async {
      await (db.update(
        db.decks,
      )..where((deck) => deck.id.equals(deckId))).write(
        DecksCompanion(
          enabledDirections: Value(encodeCardDirections(directions)),
        ),
      );

      final decoys = DriftDecoyRepository(db);
      var added = 0;
      for (final stored in await DriftEntryRepository(db).all(deckId)) {
        final existing = {
          for (final card in stored.cards)
            CardDirection(card.promptFace, card.answerFace),
        };
        final missing = [
          for (final direction in materialiseCards(stored.entry))
            if ((directions.isEmpty || directions.contains(direction)) &&
                !existing.contains(direction))
              direction,
        ];
        if (missing.isEmpty) continue;
        final entryId = stored.entry.id;
        for (final direction in missing) {
          await db
              .into(db.cards)
              .insert(
                CardsCompanion.insert(
                  entryId: entryId,
                  promptFace: direction.prompt.name,
                  answerFace: direction.answer.name,
                  due: now,
                ),
              );
        }
        added += missing.length;

        final job = await decoys.jobFor(entryId);
        final faces = {
          ...?job?.faces,
          for (final direction in missing) direction.answer,
        };
        // A new question type must not end the wait a failure set.
        final waiting = job != null && job.attempts > 0;
        final pending = [
          for (final face in faces)
            if (waiting && job.faces.contains(face) ||
                (await decoys.poolFor(entryId, face))?.isReady != true)
              face,
        ];
        if (pending.isEmpty) continue;
        if (job == null) {
          await decoys.enqueueJob(entryId, pending);
        } else {
          await decoys.updateJob(
            id: job.id,
            faces: pending,
            status: waiting ? job.status : 'pending',
            attempts: job.attempts,
            nextRetryAt: job.nextRetryAt,
          );
        }
      }
      return added;
    });
  }

  Deck _toDeck(DeckRow row) => Deck(
    id: row.id,
    name: row.name,
    language: GlossLanguage.values.byName(row.glossLang),
    enabledDirections: decodeCardDirections(row.enabledDirections).toSet(),
    createdAt: row.createdAt,
  );
}
