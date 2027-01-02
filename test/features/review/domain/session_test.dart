import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/deck/domain/gloss_language.dart';
import 'package:narai/features/decoy/domain/decoy_set.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/domain/build_session.dart';
import 'package:narai/features/review/domain/grade.dart';
import 'package:narai/features/review/domain/grading.dart';
import 'package:narai/features/review/domain/repositories.dart';
import 'package:narai/features/review/domain/review.dart';
import 'package:narai/features/review/domain/scheduler.dart';
import 'package:narai/features/review/domain/session.dart';
import 'package:narai/features/review/domain/study_day.dart';
import 'package:narai/features/review/domain/submit_answer.dart';
import 'package:narai/features/settings/domain/settings.dart';

void main() {
  test('a Round ends after its size and the recap lists the answers', () async {
    final study = FakeStudy(3);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews, roundSize: 2);

    await session.start();
    expect(session.current?.card.id, 1);

    await session.submit('kucing', 500);
    await session.next();
    expect(session.current?.card.id, 2);

    await session.submit('kucing', 500);
    await session.next();

    expect(session.phase, ReviewPhase.recap);
    expect(session.recap!.size, 2);
    expect(session.recap!.correct, 2);
    expect(session.recap!.remaining, 1);
    expect(session.recap!.last, isFalse);
    expect(session.recap!.answers.map((answer) => answer.card.card.id), [1, 2]);

    await session.startNextRound();
    expect(session.current?.card.id, 3);
    await session.finish();
    expect(reviews.endedSessions, [1]);
  });

  test(
    'a wrong Card retries at the end of the Round and once in a later Round',
    () async {
      final study = FakeStudy(2);
      final reviews = FakeReviews(study);
      final session = sessionFor(study, reviews, roundSize: 2);

      await session.start();
      expect(session.current?.card.id, 1);
      expect(
        session.current?.options,
        containsAll(['kucing', 'anjing', 'burung', 'ikan']),
      );

      await session.submit('anjing', 500);
      await session.next();
      expect(session.current?.card.id, 2);

      await session.submit('kucing', 500);
      await session.next();

      expect(session.phase, ReviewPhase.card);
      expect(session.current?.card.id, 1);
      expect(session.current?.repeat, isTrue);
      // The requeue schedules from the first attempt's FSRS state.
      expect(session.current?.card.state, CardState.review);

      await session.submit('kucing', 500);
      await session.next();

      expect(session.phase, ReviewPhase.recap);
      expect(session.recap!.roundNo, 1);
      expect(session.recap!.size, 3);
      expect(session.recap!.correct, 2);
      expect(session.recap!.remaining, 1);
      expect(session.recap!.last, isFalse);
      expect(session.recap!.answers.map((answer) => answer.card.card.id), [
        1,
        2,
        1,
      ]);

      await session.startNextRound();
      expect(session.roundNo, 2);
      expect(session.current?.card.id, 1);
      expect(session.current?.repeat, isFalse);

      await session.submit('kucing', 500);
      await session.next();

      expect(session.phase, ReviewPhase.recap);
      expect(session.recap!.roundNo, 2);
      expect(session.recap!.size, 1);
      expect(session.recap!.remaining, 0);
      expect(session.recap!.last, isTrue);
      expect(session.totals.answers, 4);
      expect(session.totals.correct, 3);
      expect(reviews.logs.map((log) => log.roundNo), [1, 1, 1, 2]);
    },
  );

  test('a double tap on the next Round starts it once', () async {
    final study = FakeStudy(2);
    final session = sessionFor(study, FakeReviews(study), roundSize: 1);
    await session.start();
    await session.submit('kucing', 500);
    await session.next();
    expect(session.phase, ReviewPhase.recap);

    await Future.wait([session.startNextRound(), session.startNextRound()]);

    expect(session.roundNo, 2);
    expect(session.phase, ReviewPhase.card);
    expect(session.current?.card.id, 2);
  });

  test('repeated wrong retries stay in the Round without duplicating the later visit', () async {
    final study = FakeStudy(1);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews, roundSize: 1);

    await session.start();
    await session.submit('anjing', 500);
    await session.next();
    await session.submit('anjing', 500);
    await session.next();
    await session.submit('kucing', 500);
    await session.next();

    expect(session.phase, ReviewPhase.recap);
    expect(session.recap!.size, 3);
    expect(session.recap!.remaining, 1);
    expect(session.recap!.last, isFalse);

    await session.startNextRound();
    await session.submit('kucing', 500);
    await session.next();

    expect(session.phase, ReviewPhase.recap);
    expect(session.recap!.size, 1);
    expect(session.recap!.last, isTrue);
    expect(reviews.logs.map((log) => log.roundNo), [1, 1, 1, 2]);
  });

  test('a returning wrong Card takes a slot in the next Round', () async {
    final study = FakeStudy(4);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews, roundSize: 2);

    await session.start();
    for (final chosen in ['anjing', 'kucing', 'kucing']) {
      await session.submit(chosen, 500);
      await session.next();
    }
    expect(session.recap!.answers.map((a) => a.card.card.id), [1, 2, 1]);
    expect(session.recap!.remaining, 3);

    await session.startNextRound();
    for (var i = 0; i < 2; i++) {
      await session.submit('kucing', 500);
      await session.next();
    }
    expect(session.phase, ReviewPhase.recap);
    expect(session.recap!.answers.map((a) => a.card.card.id), [1, 3]);
    expect(session.recap!.remaining, 1);
  });

  test('a guessed correct again waits for the next Round', () async {
    final study = FakeStudy(1);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews, roundSize: 1);

    await session.start();
    await session.submit('kucing', 500, guessed: true);
    await session.next();

    expect(session.phase, ReviewPhase.recap);
    expect(session.recap!.roundNo, 1);
    expect(session.recap!.size, 1);
    expect(session.recap!.remaining, 1);
    expect(session.recap!.last, isFalse);

    await session.startNextRound();
    expect(session.current?.card.id, 1);
    expect(session.current?.repeat, isFalse);

    await session.submit('kucing', 500);
    await session.next();
    expect(session.phase, ReviewPhase.recap);
    expect(session.recap!.last, isTrue);
  });

  test(
    'a Card wrong again in a later Round stays due until right first try',
    () async {
      final study = FakeStudy(1);
      final reviews = FakeReviews(study);
      final session = sessionFor(study, reviews, roundSize: 1);

      await session.start();
      await session.submit('anjing', 500);
      await session.next();
      await session.submit('kucing', 500);
      await session.next();
      await session.startNextRound();

      expect(session.current?.repeat, isFalse);
      await session.submit('anjing', 500);
      await session.next();
      expect(session.current?.repeat, isTrue);

      await session.submit('kucing', 500);
      await session.next();

      expect(session.phase, ReviewPhase.recap);
      expect(session.recap!.roundNo, 2);
      expect(session.recap!.size, 2);
      expect(session.recap!.remaining, 1);

      await session.startNextRound();
      await session.submit('kucing', 500);
      await session.next();
      expect(session.recap!.last, isTrue);
      expect(reviews.logs.map((log) => log.roundNo), [1, 1, 2, 2, 3]);
    },
  );

  test('reshow rebuilds the options from the refilled pool', () async {
    final study = FakeStudy(1);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews);
    await session.start();
    expect(session.current!.options, contains('anjing'));

    study.decoys[1] = const DecoySet(
      id: 1,
      entryId: 1,
      answerFace: Face.gloss,
      decoys: ['sapi', 'ayam', 'bebek'],
    );
    await session.reshow();

    expect(
      session.current!.options,
      containsAll(['kucing', 'sapi', 'ayam', 'bebek']),
    );
  });

  test('a Card that reaches the leech threshold is not requeued', () async {
    final study = FakeStudy(1);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews, leechThreshold: 1);

    await session.start();
    await session.submit('anjing', 500);
    await session.next();

    expect(session.phase, ReviewPhase.recap);
    expect(session.recap!.last, isTrue);
  });

  group('after a wrong answer', () {
    test('the Card returns even when the daily limit is used up', () async {
      for (final dailyReviews in [3, 2, 1]) {
        final study = FakeStudy(2);
        final session = sessionFor(
          study,
          FakeReviews(study),
          dailyReviews: dailyReviews,
        );
        await session.start();
        await session.submit('anjing', 500);
        expect(session.afterWrong, AfterWrong.returns, reason: '$dailyReviews');

        await session.next();
        while (session.phase == ReviewPhase.card) {
          expect(session.afterWrong, isNull);
          await session.submit('kucing', 500);
          expect(session.afterWrong, isNull);
          await session.next();
        }
        expect(
          session.recap!.answers.where((answer) => answer.card.repeat).length,
          1,
        );
      }
    });

    test('a later session still asks it after the daily limit', () async {
      final study = FakeStudy(3);
      final reviews = FakeReviews(study);
      final first = sessionFor(study, reviews, dailyReviews: 1);
      await first.start();
      await first.submit('anjing', 500);
      await first.finish();

      Future<int> due() => eligibleDueCount(
        study: study,
        reviews: reviews,
        now: DateTime.utc(2026, 12, 8, 10),
        settings: const AppSettings(dailyReviews: 1),
      );
      expect(await due(), 1);

      final second = sessionFor(study, reviews, dailyReviews: 1);
      await second.start();
      expect((second.current?.card.id, second.dueTotal), (1, 1));
      await second.submit('kucing', 500);
      await second.next();
      expect(second.recap!.last, isTrue);
      expect(await due(), 0);

      final third = sessionFor(study, reviews, dailyReviews: 1);
      await third.start();
      expect(third.phase, ReviewPhase.finished);
      expect(third.endReason, ReviewEndReason.dailyLimit);
    });

    test('a suspended Card says so instead', () async {
      final study = FakeStudy(1);
      final session = sessionFor(study, FakeReviews(study), leechThreshold: 1);
      await session.start();
      await session.submit('anjing', 500);
      expect(session.afterWrong, AfterWrong.suspended);
      expect(study.cards.single.suspended, isTrue);
    });
  });

  test('the Round knows its results and what is still to come', () async {
    final study = FakeStudy(4);
    final session = sessionFor(study, FakeReviews(study), roundSize: 3);

    await session.start();
    expect(session.roundResults, isEmpty);
    expect(session.roundPending, 2);
    await session.submit('anjing', 500);
    // The retry joins the two Cards not shown yet.
    expect(session.roundResults, [false]);
    expect(session.roundPending, 3);
    await session.next();
    expect(session.roundResults, [false]);
    expect(session.roundPending, 2);
    for (final pending in [1, 0]) {
      await session.submit('kucing', 500);
      await session.next();
      expect(session.roundPending, pending);
    }
    await session.submit('kucing', 500);
    expect(session.roundResults, [false, true, true, true]);
    expect(session.roundPending, 0);
    await session.next();

    // Card 4 and the later visit of Card 1.
    await session.startNextRound();
    expect(session.roundResults, isEmpty);
    expect(session.roundPending, 1);
  });

  test(
    'what is still to come stops at the daily limit, plus retries',
    () async {
      final study = FakeStudy(5);
      final session = sessionFor(study, FakeReviews(study), dailyReviews: 3);
      await session.start();
      expect(session.roundPending, 2);
      await session.submit('anjing', 500);
      expect(session.roundPending, 3);
    },
  );

  test('missed words list each Entry once with its latest choice', () async {
    final study = FakeStudy(2);
    final session = sessionFor(study, FakeReviews(study));
    await session.start();
    expect(session.missed, isEmpty);
    // Card 1 wrong, Card 2 correct, Card 1 wrong again, then correct.
    for (final choice in ['anjing', 'kucing', 'burung', 'kucing']) {
      await session.submit(choice, 500);
      await session.next();
    }
    final missed = session.missed.single;
    expect((missed.card.entry.id, missed.review.chosen), (1, 'burung'));
  });

  test('the daily Review cap ends the session', () async {
    final study = FakeStudy(2);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews, dailyReviews: 1);

    await session.start();
    await session.submit('kucing', 500);
    await session.next();

    expect(session.phase, ReviewPhase.recap);
    expect(session.recap!.size, 1);
    expect(session.recap!.remaining, 0);
    expect(session.recap!.last, isTrue);
    expect(session.recap!.limitReached, isTrue);

    await session.startNextRound();
    expect(session.phase, ReviewPhase.finished);
  });

  test('the daily Review cap resets across the day boundary', () async {
    final study = FakeStudy(3);
    final reviews = FakeReviews(study);
    var now = DateTime(2026, 12, 9, 3, 59);
    final session = sessionFor(
      study,
      reviews,
      dailyReviews: 2,
      clock: () => now,
    );

    await session.start();
    await session.submit('kucing', 500);
    await session.next();
    expect(session.current?.card.id, 2);

    now = DateTime(2026, 12, 9, 4, 1);
    await session.submit('kucing', 500);
    await session.next();

    expect(session.phase, ReviewPhase.card);
    expect(session.current?.card.id, 3);
  });

  test('the daily new-Entry limit leaves fresh Cards hidden', () async {
    final study = FakeStudy(1);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews, dailyNewEntries: 0);

    await session.start();

    expect(session.phase, ReviewPhase.finished);
    expect(session.totals.answers, 0);
  });

  test(
    'the answered Card stays answered until the next one is ready',
    () async {
      final study = FakeStudy(2);
      final session = sessionFor(study, FakeReviews(study));
      await session.start();
      final answered = session.current;
      await session.submit('kucing', 500);

      final advancing = session.next();
      expect(session.current, same(answered));
      expect(session.lastReview, isNotNull);
      expect(session.busy, isTrue);
      await session.next();
      await advancing;

      expect(session.busy, isFalse);
      expect(session.lastReview, isNull);
      expect(session.current!.card.id, isNot(answered!.card.id));
      expect(session.totals.answers, 1);
    },
  );

  test('progress counts each Card once and only when correct', () async {
    final study = FakeStudy(3);
    final session = sessionFor(study, FakeReviews(study), roundSize: 1);

    await session.start();
    expect((session.correctCards, session.dueTotal), (0, 3));

    await session.submit('anjing', 500);
    expect((session.correctCards, session.dueTotal), (0, 3));
    await session.next();
    expect(session.current?.card.id, 1);
    await session.submit('kucing', 500);
    expect((session.correctCards, session.dueTotal), (1, 3));
    await session.next();

    // The later-Round revisit of the same Card does not count again.
    await session.startNextRound();
    expect(session.correctCards, 1);
    while (session.phase != ReviewPhase.finished) {
      await session.submit('kucing', 500);
      await session.next();
      if (session.phase == ReviewPhase.recap) {
        if (session.recap!.last) break;
        await session.startNextRound();
      }
    }
    expect((session.correctCards, session.dueTotal), (3, 3));
  });

  test('a new session restarts at zero over what is still due', () async {
    final study = FakeStudy(3);
    final reviews = FakeReviews(study);
    final first = sessionFor(study, reviews);
    await first.start();
    await first.submit('kucing', 500);
    await first.finish();

    final second = sessionFor(study, reviews);
    await second.start();
    expect((second.correctCards, second.dueTotal), (0, 2));
  });

  test('the due total respects both daily limits', () async {
    final reviewCapped = FakeStudy(5);
    final capped = sessionFor(
      reviewCapped,
      FakeReviews(reviewCapped),
      dailyReviews: 3,
    );
    await capped.start();
    expect(capped.dueTotal, 3);

    final newCapped = FakeStudy(5);
    final limited = sessionFor(
      newCapped,
      FakeReviews(newCapped),
      dailyNewEntries: 2,
    );
    await limited.start();
    expect(limited.dueTotal, 2);
    await limited.submit('kucing', 500);
    await limited.next();
    await limited.submit('kucing', 500);
    expect((limited.correctCards, limited.dueTotal), (2, 2));
  });

  test('the recap counts only what both daily limits still allow', () async {
    for (final (dailyReviews, dailyNewEntries) in [(4, 20), (200, 4)]) {
      final study = FakeStudy(6);
      final session = sessionFor(
        study,
        FakeReviews(study),
        roundSize: 1,
        dailyReviews: dailyReviews,
        dailyNewEntries: dailyNewEntries,
      );
      await session.start();
      await session.submit('kucing', 500);
      await session.next();
      expect(session.recap!.remaining, 3);
    }
  });

  test('a Card becoming ready mid-session waits for the next one', () async {
    final study = FakeStudy(2);
    final held = study.cards.removeLast();
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews);

    await session.start();
    await session.submit('kucing', 500);
    study.cards.add(held);
    await session.next();
    expect((session.correctCards, session.dueTotal), (1, 1));
    expect(session.recap!.last, isTrue);

    final second = sessionFor(study, reviews);
    await second.start();
    expect(second.current?.card.id, held.id);
  });

  for (final firstTry in ['kucing', 'anjing']) {
    test('Cards unlocked after answering $firstTry do not join', () async {
      final study = FakeStudy(1);
      study.cards.add(
        Card(
          id: 2,
          entryId: 1,
          promptFace: Face.gloss,
          answerFace: Face.kanji,
          due: DateTime.utc(2026, 12, 8, 9),
        ),
      );
      final reviews = FakeReviews(study);
      final session = sessionFor(study, reviews);

      await session.start();
      await session.submit(firstTry, 500);
      await session.next();
      while (!(session.recap?.last ?? false)) {
        if (session.phase == ReviewPhase.recap) await session.startNextRound();
        expect(session.current?.card.id, 1);
        await session.submit('kucing', 500);
        await session.next();
      }
      expect((session.correctCards, session.dueTotal), (1, 1));

      final second = sessionFor(study, reviews);
      await second.start();
      expect(second.current?.card.id, 2);
    });
  }

  test('scheduling uses the configured day boundary', () async {
    final study = FakeStudy(1);
    final reviews = FakeReviews(study);
    final scheduler = FakeScheduler();
    final session = ReviewSession(
      deckId: 1,
      settings: const AppSettings(dayBoundaryHour: 6),
      build: BuildSession(study),
      study: study,
      reviews: reviews,
      submitAnswer: SubmitAnswer(reviews: reviews, scheduler: scheduler),
      clock: () => DateTime.utc(2026, 12, 8, 10),
    );

    await session.start();
    await session.submit('kucing', 500);
    expect(scheduler.dayBoundaryHour, 6);
  });

  test('the study day starts at the configured boundary', () {
    final before = DateTime(2026, 12, 8, 2, 30);
    final after = DateTime(2026, 12, 8, 5);

    expect(studyDayStart(before, 4), DateTime(2026, 12, 7, 4));
    expect(studyDayStart(after, 4), DateTime(2026, 12, 8, 4));
  });
}

ReviewSession sessionFor(
  FakeStudy study,
  FakeReviews reviews, {
  int roundSize = 7,
  int dailyReviews = 200,
  int dailyNewEntries = 20,
  int leechThreshold = 8,
  DateTime Function()? clock,
}) {
  final settings = AppSettings(
    roundSize: roundSize,
    dailyReviews: dailyReviews,
    dailyNewEntries: dailyNewEntries,
    leechThreshold: leechThreshold,
  );
  return ReviewSession(
    deckId: 1,
    settings: settings,
    build: BuildSession(study),
    study: study,
    reviews: reviews,
    submitAnswer: SubmitAnswer(reviews: reviews, scheduler: FakeScheduler()),
    clock: clock ?? () => DateTime.utc(2026, 12, 8, 10),
  );
}

class FakeStudy implements StudyRepository {
  FakeStudy(int count)
    : cards = [
        for (var index = 1; index <= count; index++)
          Card(
            id: index,
            entryId: index,
            promptFace: Face.kanji,
            answerFace: Face.gloss,
            due: DateTime.utc(2026, 12, 8, 9),
          ),
      ],
      entries = {
        for (var index = 1; index <= count; index++)
          index: Entry(
            id: index,
            kanji: '猫$index',
            reading: 'ねこ',
            gloss: 'kucing',
            glossLanguage: GlossLanguage.id,
          ),
      },
      decoys = {
        for (var index = 1; index <= count; index++)
          index: DecoySet(
            id: index,
            entryId: index,
            answerFace: Face.gloss,
            decoys: const ['anjing', 'burung', 'ikan'],
          ),
      };

  final List<Card> cards;
  final Map<int, Entry> entries;
  final Map<int, DecoySet> decoys;
  final Set<int> reviewedEntries = {};

  @override
  Future<List<Card>> dueCards(
    DateTime now, {
    int? deckId,
    bool shuffled = false,
  }) async => [
    for (final card in cards)
      if (!card.suspended && !card.due!.isAfter(now)) card,
  ];

  @override
  Future<List<Card>> cardsForEntry(int entryId) async =>
      cards.where((card) => card.entryId == entryId).toList();

  @override
  Future<Card?> cardById(int id) async =>
      cards.where((card) => card.id == id).firstOrNull;

  @override
  Future<bool> hasReviews(int entryId) async =>
      reviewedEntries.contains(entryId);

  @override
  Future<Entry?> entryById(int id) async => entries[id];

  @override
  Future<DecoySet?> decoySetFor(int entryId, Face answerFace) async =>
      decoys[entryId];
}

class FakeReviews implements ReviewRepository {
  FakeReviews(this.study);

  final FakeStudy study;
  final List<Review> logs = [];
  final List<int> endedSessions = [];

  @override
  Future<void> record(
    Review review,
    ScheduledCard schedule, {
    int leechThreshold = 8,
  }) async {
    logs.add(review);
    final index = study.cards.indexWhere((card) => card.id == review.cardId);
    final card = study.cards[index];
    study.reviewedEntries.add(card.entryId);
    final lapses = card.lapses + (review.grade == Grade.again ? 1 : 0);
    study.cards[index] = Card(
      id: card.id,
      entryId: card.entryId,
      promptFace: card.promptFace,
      answerFace: card.answerFace,
      due: schedule.due,
      stability: schedule.stability,
      difficulty: schedule.difficulty,
      state: schedule.state,
      lastReviewedAt: review.reviewedAt,
      reps: card.reps + 1,
      lapses: lapses,
      suspended: review.grade == Grade.again && lapses >= leechThreshold,
    );
  }

  @override
  Future<GradingHistory> historyFor(Card card) async =>
      const GradingHistory([]);

  @override
  Future<int> count() async => logs.length;

  @override
  Future<int> countCardsSince(DateTime since) async => {
    for (final log in logs)
      if (!log.reviewedAt.isBefore(since)) log.cardId,
  }.length;

  @override
  Future<int> countNewEntriesSince(DateTime since) async => 0;

  @override
  Future<int> startSession(int roundSize, DateTime now) async => 1;

  @override
  Future<void> endSession(int id, DateTime now) async => endedSessions.add(id);

  @override
  Future<void> unsuspendForEntry(int entryId) async {}
}

class FakeScheduler implements Scheduler {
  int? dayBoundaryHour;

  @override
  ScheduledCard schedule({
    required DateTime now,
    required Grade grade,
    required Card card,
    int dayBoundaryHour = 4,
  }) {
    this.dayBoundaryHour = dayBoundaryHour;
    return ScheduledCard(
      due: now.add(
        grade == Grade.again
            ? const Duration(minutes: 1)
            : const Duration(days: 1),
      ),
      stability: 3,
      difficulty: 5,
      state: CardState.review,
    );
  }
}
