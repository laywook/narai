import 'dart:math';

import '../../settings/domain/settings.dart';
import 'build_session.dart';
import 'grade.dart';
import 'repositories.dart';
import 'review.dart';
import 'study_day.dart';
import 'submit_answer.dart';

enum ReviewPhase { card, recap, finished }

enum ReviewEndReason { noCards, dailyLimit, ended }

/// What a wrong answer means for its Card: it returns at the end of this Round,
/// it is suspended until its Entry is edited, or neither, because the daily
/// limit ends the Round first.
enum AfterWrong { returns, suspended, neither }

/// One answered Card on a Round.
class SessionAnswer {
  const SessionAnswer({required this.card, required this.review});

  final SessionCard card;
  final Review review;
}

/// The summary shown when a Round ends.
class RoundRecap {
  const RoundRecap({
    required this.roundNo,
    required this.answers,
    required this.remaining,
    required this.last,
    required this.limitReached,
  });

  final int roundNo;
  final List<SessionAnswer> answers;

  /// Cards still waiting after this Round: due Cards, wrong ones included, within the
  /// daily limits.
  final int remaining;

  /// The last Round, so the recap also shows Session totals.
  final bool last;

  /// Whether the daily Review limit, not a lack of Cards, ends the Session.
  final bool limitReached;

  int get size => answers.length;
  int get correct => answers.where((answer) => answer.review.correct).length;
  int get averageMs => answers.isEmpty
      ? 0
      : answers.fold(0, (sum, answer) => sum + answer.review.responseMs) ~/
            answers.length;
}

class SessionTotals {
  const SessionTotals({
    required this.answers,
    required this.correct,
    required this.averageMs,
  });

  final int answers;
  final int correct;
  final int averageMs;
}

/// A sitting of Rounds over due Cards. It owns the in-session repeat: a wrong
/// Card comes back at the end of its Round. It also stays due today, so a later
/// Round presents it like any other Card.
class ReviewSession {
  ReviewSession({
    required this.deckId,
    required this.settings,
    required this.build,
    required this.study,
    required this.reviews,
    required this.submitAnswer,
    DateTime Function()? clock,
    Random? random,
  }) : _clock = clock ?? DateTime.now,
       _random = random ?? Random();

  final int deckId;
  final AppSettings settings;
  final BuildSession build;
  final StudyRepository study;
  final ReviewRepository reviews;
  final SubmitAnswer submitAnswer;
  final DateTime Function() _clock;
  final Random _random;

  int? _sessionId;
  int _roundNo = 1;
  ReviewPhase _phase = ReviewPhase.finished;
  ReviewEndReason _endReason = ReviewEndReason.ended;
  final List<SessionAnswer> _roundAnswers = [];
  final List<SessionAnswer> _allAnswers = [];
  final List<SessionCard> _retry = [];
  final Set<int> _answeredCardIds = {};
  final Set<int> _roundCardIds = {};

  /// The Cards this session still has to finish, fixed at the start. Cards that
  /// unlock or get their Decoys meanwhile wait for the next session.
  Set<int> _sessionCardIds = const {};
  DateTime? _dayStart;
  int _reviewsToday = 0;
  int _dueTotal = 0;

  /// How many different Cards this Round set out to show.
  int _roundCards = 0;
  AfterWrong? _afterWrong;
  SessionCard? _current;
  Review? _lastReview;
  RoundRecap? _recap;
  bool _started = false;
  bool _busy = false;

  ReviewPhase get phase => _phase;
  ReviewEndReason get endReason => _endReason;

  /// Distinct Cards answered correctly this session, on any attempt.
  int get correctCards => {
    for (final answer in _allAnswers)
      if (answer.review.correct) answer.card.card.id,
  }.length;

  /// The session's Cards within the daily limits. Only a new study day's
  /// Review allowance can raise it.
  int get dueTotal => max(_dueTotal, _answeredCardIds.length);

  SessionCard? get current => _current;
  Review? get lastReview => _lastReview;
  RoundRecap? get recap => _recap;

  /// Set while a wrong answer is showing.
  AfterWrong? get afterWrong => _afterWrong;

  /// This Round's answers so far, in order: whether each was correct.
  List<bool> get roundResults => [
    for (final answer in _roundAnswers) answer.review.correct,
  ];

  /// Cards this Round still shows after the current one, retries included.
  int get roundPending {
    final unanswered = _current != null && _lastReview == null ? 1 : 0;
    return max(
      0,
      min(_unshownRoundCards + _retry.length, _reviewsLeft - unanswered),
    );
  }

  /// The latest wrong answer of each Entry missed this session.
  List<SessionAnswer> get missed => {
    for (final answer in _allAnswers)
      if (!answer.review.correct) answer.card.entry.id: answer,
  }.values.toList();

  int get _unshownRoundCards => max(0, _roundCards - _roundCardIds.length);
  int get _reviewsLeft => max(0, settings.dailyReviews - _reviewsToday);
  int get roundNo => _roundNo;

  /// Whether an answer or the move to the next Card is still running.
  bool get busy => _busy;

  SessionTotals get totals {
    final average = _allAnswers.isEmpty
        ? 0
        : _allAnswers.fold(
                0,
                (sum, answer) => sum + answer.review.responseMs,
              ) ~/
              _allAnswers.length;
    return SessionTotals(
      answers: _allAnswers.length,
      correct: _allAnswers.where((answer) => answer.review.correct).length,
      averageMs: average,
    );
  }

  Future<void> start() async {
    if (_started) return;
    _started = true;

    final now = _clock();
    final dayStart = studyDayStart(now, settings.dayBoundaryHour);
    _dayStart = dayStart;
    _reviewsToday = await reviews.countSince(dayStart);
    _sessionId = await reviews.startSession(settings.roundSize, now);

    if (_reviewsToday >= settings.dailyReviews) {
      _endReason = ReviewEndReason.dailyLimit;
      _phase = ReviewPhase.finished;
      await _endSession();
      return;
    }
    final newToday = await reviews.countNewEntriesSince(dayStart);
    _sessionCardIds = await build.available(
      now,
      deckId: deckId,
      settings: settings,
      newEntryLimit: max(0, settings.dailyNewEntries - newToday),
      shuffled: true,
    );
    _dueTotal = min(
      _sessionCardIds.length,
      settings.dailyReviews - _reviewsToday,
    );
    _roundCards = min(settings.roundSize, _dueTotal);
    await _advance(now);
  }

  Future<Review> submit(
    String chosen,
    int responseMs, {
    bool guessed = false,
  }) async {
    final card = _current;
    if (_phase != ReviewPhase.card || card == null || _lastReview != null) {
      throw StateError('No unanswered Card is showing');
    }
    if (_busy) throw StateError('The previous action is still running');
    _busy = true;

    try {
      final now = _clock();
      await _syncDay(now);
      final review = await submitAnswer(
        sessionCard: card,
        chosen: chosen,
        responseMs: responseMs,
        now: now,
        guessed: guessed,
        sessionId: _sessionId,
        roundNo: _roundNo,
        leechThreshold: settings.leechThreshold,
        dayBoundaryHour: settings.dayBoundaryHour,
      );

      _reviewsToday++;
      _lastReview = review;
      final answer = SessionAnswer(card: card, review: review);
      _roundAnswers.add(answer);
      _allAnswers.add(answer);
      if (review.grade != Grade.again) {
        if (!card.repeat) _sessionCardIds.remove(card.card.id);
      } else if ((!review.correct || card.repeat) &&
          card.card.lapses + 1 < settings.leechThreshold) {
        _retry.add(card);
      }
      _afterWrong = review.correct
          ? null
          : _retry.lastOrNull != card
          ? AfterWrong.suspended
          // Every Card before it in the Round uses up a Review first.
          : _unshownRoundCards + _retry.length <= _reviewsLeft
          ? AfterWrong.returns
          : AfterWrong.neither;
      return review;
    } finally {
      _busy = false;
    }
  }

  /// Leaves the answered Card for the next due Card or this Round's retry; when
  /// neither remains, the Round recap is shown.
  Future<void> next() async {
    if (_lastReview == null || _busy) return;

    _busy = true;
    try {
      final now = _clock();
      await _syncDay(now);
      await _advance(now);
      // Cleared last, so the answered Card never looks unanswered meanwhile.
      _lastReview = null;
      _afterWrong = null;
    } finally {
      _busy = false;
    }
  }

  /// Starts the next Round from the recap; a no-op outside a recap.
  Future<void> startNextRound() async {
    if (_phase != ReviewPhase.recap || _busy) return;

    _busy = true;
    try {
      final now = _clock();
      await _syncDay(now);
      _roundNo++;
      _roundAnswers.clear();
      _roundCards = min(settings.roundSize, _recap?.remaining ?? 0);
      _recap = null;
      _phase = ReviewPhase.card;
      _roundCardIds.clear();
      _retry.clear();
      await _advance(now);
    } finally {
      _busy = false;
    }
  }

  Future<void> finish() async {
    _endReason = ReviewEndReason.ended;
    _phase = ReviewPhase.finished;
    _current = null;
    _recap = null;
    _lastReview = null;
    await _endSession();
  }

  Future<void> _endSession() async {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    _sessionId = null;
    await reviews.endSession(sessionId, _clock());
  }

  /// Moves the daily Review count to the study day containing [now]. A session
  /// left open across the day boundary must not keep yesterday's allowance.
  Future<void> _syncDay(DateTime now) async {
    final start = studyDayStart(now, settings.dayBoundaryHour);
    final current = _dayStart;
    if (current != null && !start.isAfter(current)) return;
    _dayStart = start;
    _reviewsToday = await reviews.countSince(start);
  }

  /// Shows the current Card again with fresh options after a bad-Decoy report.
  Future<void> reshow() async {
    final card = _current;
    if (card == null || _lastReview != null) return;
    final decoySet = await study.decoySetFor(
      card.card.entryId,
      card.card.answerFace,
    );
    if (decoySet == null) return;
    _current = SessionCard(
      card: card.card,
      entry: card.entry,
      decoySet: decoySet,
      repeat: card.repeat,
      random: _random,
    );
  }

  Future<void> _advance(DateTime now) async {
    await _syncDay(now);
    final next = await _nextPresentable(now);
    if (next == null) {
      await _enterRecap();
      return;
    }
    _current = next;
    _phase = ReviewPhase.card;
  }

  Future<SessionCard?> _nextPresentable(DateTime now) async {
    if (_reviewsToday >= settings.dailyReviews) return null;
    if (_roundCardIds.length < settings.roundSize) {
      final card = await build(
        now,
        deckId: deckId,
        settings: settings,
        skip: _roundCardIds,
        only: _sessionCardIds,
      );
      if (card != null) {
        _answeredCardIds.add(card.card.id);
        _roundCardIds.add(card.card.id);
        return card;
      }
    }
    return _takeRetry();
  }

  /// Rebuilds a retry from its current stored state so a second attempt
  /// schedules from the previous attempt's FSRS result, not a stale one.
  Future<SessionCard?> _takeRetry() async {
    while (_retry.isNotEmpty) {
      final queued = _retry.removeAt(0);
      final fresh = await study.cardById(queued.card.id);
      if (fresh == null || fresh.suspended) continue;
      final decoySet = await study.decoySetFor(fresh.entryId, fresh.answerFace);
      if (decoySet == null) continue;
      return SessionCard(
        card: fresh,
        entry: queued.entry,
        decoySet: decoySet,
        repeat: true,
        random: _random,
      );
    }
    return null;
  }

  Future<void> _enterRecap() async {
    if (_roundAnswers.isEmpty) {
      _endReason = _reviewsToday >= settings.dailyReviews
          ? ReviewEndReason.dailyLimit
          : ReviewEndReason.noCards;
      _phase = ReviewPhase.finished;
      _current = null;
      _recap = null;
      await _endSession();
      return;
    }

    final remaining = await _remaining();
    _current = null;
    _lastReview = null;
    _recap = RoundRecap(
      roundNo: _roundNo,
      answers: List.unmodifiable(_roundAnswers),
      remaining: remaining,
      last: remaining == 0,
      limitReached: _reviewsLeft == 0,
    );
    _phase = ReviewPhase.recap;
  }

  /// What the session could still present: the daily Review cap applies, locked
  /// directions and suspended Cards are excluded.
  Future<int> _remaining() async {
    if (_reviewsLeft == 0) return 0;
    final available = await build.available(
      _clock(),
      deckId: deckId,
      settings: settings,
      only: _sessionCardIds,
    );
    return min(available.length, _reviewsLeft);
  }
}

/// How many Cards a Review could present at [now], applying the daily limits
/// when [reviews] is available, enabled directions and unlock stability.
Future<int> eligibleDueCount({
  required StudyRepository study,
  required DateTime now,
  required AppSettings settings,
  ReviewRepository? reviews,
  int? deckId,
}) async {
  if (reviews != null) {
    final dayStart = studyDayStart(now, settings.dayBoundaryHour);
    final reviewsLeft =
        settings.dailyReviews - await reviews.countSince(dayStart);
    if (reviewsLeft <= 0) return 0;
    final newLeft =
        settings.dailyNewEntries - await reviews.countNewEntriesSince(dayStart);
    final due = await BuildSession(study).available(
      now,
      deckId: deckId,
      settings: settings,
      newEntryLimit: max(0, newLeft),
    );
    return min(due.length, reviewsLeft);
  }
  final due = await BuildSession(study)
      .available(now, deckId: deckId, settings: settings);
  return due.length;
}
