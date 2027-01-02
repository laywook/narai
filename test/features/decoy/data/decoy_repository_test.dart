import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/decoy/data/decoy_repository.dart';
import 'package:narai/features/decoy/domain/decoy_pool.dart';
import 'package:narai/features/note/domain/face.dart';

import '../../../support/seed.dart';

void main() {
  late AppDatabase db;
  late DriftDecoyRepository decoys;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    decoys = DriftDecoyRepository(db);
  });

  tearDown(() => db.close());

  test('a job an older version paused resumes at its retry time', () async {
    final deck = await seedDeck(db);
    final entryId = await db
        .into(db.entries)
        .insert(
          EntriesCompanion.insert(
            deckId: Value(deck.id),
            writing: 'kanji',
            kanji: '猫',
            reading: 'ねこ',
            gloss: 'kucing',
            createdAt: DateTime(2026, 12, 12),
          ),
        );
    await decoys.enqueueJob(entryId, [Face.gloss]);
    final tomorrow = DateTime(2026, 12, 13);

    await db
        .update(db.generationJobs)
        .write(
          GenerationJobsCompanion(
            status: const Value('paused'),
            nextRetryAt: Value(tomorrow),
          ),
        );

    expect(await decoys.dueJobs(DateTime(2026, 12, 12, 23)), isEmpty);
    final resumed = await decoys.dueJobs(tomorrow);
    expect(resumed, hasLength(1));
    expect(resumed.single.status, 'paused');
    expect(resumed.single.faces, [Face.gloss]);
    expect(resumed.single.nextRetryAt, tomorrow);
  });

  group('the next upgrade retry', () {
    final now = DateTime(2026, 12, 12);
    late int deckId;

    setUp(() async => deckId = (await seedDeck(db)).id);

    Future<int> entryWithPool(String source, Face face) async {
      final entryId = await db
          .into(db.entries)
          .insert(
            EntriesCompanion.insert(
              deckId: Value(deckId),
              writing: 'kanji',
              kanji: '猫',
              reading: 'ねこ',
              gloss: 'kucing',
              createdAt: now,
            ),
          );
      await decoys.savePool(
        entryId: entryId,
        answerFace: face,
        lang: 'id',
        decoys: const ['anjing', 'burung', 'ikan'],
        status: DecoyPoolStatus.ready,
        source: source,
        promptVersion: '',
        now: now,
      );
      return entryId;
    }

    Future<void> addJob(int entryId, DateTime? retryAt) async {
      await decoys.enqueueJob(entryId, [Face.gloss]);
      await decoys.updateJob(
        id: (await decoys.jobFor(entryId))!.id,
        faces: [Face.gloss],
        status: 'failed',
        attempts: 1,
        nextRetryAt: retryAt,
      );
    }

    test('is none without a waiting job', () async {
      expect(await decoys.nextUpgradeRetryAt(), isNull);

      await entryWithPool(DecoySources.fallback, Face.gloss);
      await addJob(
        await entryWithPool(DecoySources.fallback, Face.gloss),
        null,
      );

      expect(await decoys.nextUpgradeRetryAt(), isNull);
    });

    test('is the earliest wait, even one already past', () async {
      final past = DateTime(2026, 12, 11);
      for (final (source, face, retryAt) in [
        (DecoySources.fallback, Face.gloss, DateTime(2026, 12, 14)),
        (DecoySources.fallback, Face.kanji, past),
        (DecoySources.dictionary, Face.kanji, DateTime(2026, 12, 13)),
      ]) {
        await addJob(await entryWithPool(source, face), retryAt);
      }

      expect(await decoys.nextUpgradeRetryAt(), past);
    });

    test('ignores a job whose pools cannot be upgraded', () async {
      for (final (source, face) in [
        (DecoySources.llm, Face.gloss),
        (DecoySources.manual, Face.kanji),
        (DecoySources.dictionary, Face.gloss),
        (DecoySources.fallback, Face.reading),
      ]) {
        await addJob(await entryWithPool(source, face), now);
      }

      expect(await decoys.nextUpgradeRetryAt(), isNull);
    });

    test("follows only an Entry's newest job", () async {
      final entryId = await entryWithPool(DecoySources.fallback, Face.gloss);
      await addJob(entryId, DateTime(2026, 12, 13));
      await addJob(entryId, DateTime(2026, 12, 14));

      expect(await decoys.nextUpgradeRetryAt(), DateTime(2026, 12, 14));

      await addJob(entryId, null);

      expect(await decoys.nextUpgradeRetryAt(), isNull);
    });
  });

  test('a source-guarded save never replaces another source', () async {
    final deck = await seedDeck(db);
    final entryId = await db
        .into(db.entries)
        .insert(
          EntriesCompanion.insert(
            deckId: Value(deck.id),
            writing: 'kanji',
            kanji: '猫',
            reading: 'ねこ',
            gloss: 'kucing',
            createdAt: DateTime(2026, 12, 12),
          ),
        );
    await decoys.savePool(
      entryId: entryId,
      answerFace: Face.gloss,
      lang: 'id',
      decoys: const ['anjing', 'burung', 'ikan'],
      status: DecoyPoolStatus.ready,
      source: DecoySources.manual,
      promptVersion: 'manual-v1',
      now: DateTime(2026, 12, 12),
    );

    final replaced = await decoys.savePool(
      entryId: entryId,
      answerFace: Face.gloss,
      lang: 'id',
      decoys: const ['merah', 'biru', 'hijau'],
      status: DecoyPoolStatus.ready,
      source: DecoySources.llm,
      promptVersion: 'decoys-v1',
      now: DateTime(2026, 12, 12),
      replaceSource: DecoySources.fallback,
    );

    expect(replaced, isFalse);
    final pool = (await decoys.poolFor(entryId, Face.gloss))!;
    expect(pool.source, DecoySources.manual);
    expect(pool.decoys, ['anjing', 'burung', 'ikan']);
  });
}
