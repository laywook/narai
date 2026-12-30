import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/action_bar.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/page_body.dart';
import '../../deck/domain/deck.dart';
import '../../settings/domain/settings.dart';
import '../domain/build_session.dart';
import '../domain/session.dart';
import 'finish_view.dart';
import 'providers.dart';
import 'question_view.dart';
import 'recap_view.dart';

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, required this.deck});

  final Deck deck;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen>
    with WidgetsBindingObserver {
  final Stopwatch _responseTime = Stopwatch();
  ReviewSession? _session;
  AppSettings _settings = const AppSettings();
  Object? _error;
  StackTrace? _stackTrace;
  bool _loading = true;
  bool _reporting = false;

  /// Leaves a correct answer by itself when the setting is on.
  Timer? _autoNext;

  /// Runs just after an automatic move, when a stray second tap would land on
  /// the new Card's options.
  Timer? _tapGuard;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Settings are an enhancement: a preview or a test without a database
      // still reviews with the defaults.
      final settings = await _loadSettings();
      _settings = settings;
      final session = ReviewSession(
        deckId: widget.deck.id,
        settings: settings,
        build: ref.read(buildSessionProvider),
        study: ref.read(studyRepositoryProvider),
        reviews: ref.read(reviewRepositoryProvider),
        submitAnswer: ref.read(submitAnswerProvider),
      );
      await session.start();
      if (!mounted) return;
      setState(() {
        _session = session;
        _loading = false;
      });
      _startTimerAfterFrame();
    } catch (error, stackTrace) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _stackTrace = stackTrace;
        _loading = false;
      });
    }
  }

  Future<AppSettings> _loadSettings() async {
    try {
      return await ref.read(settingsRepositoryProvider).load();
    } catch (_) {
      return const AppSettings();
    }
  }

  /// A reminder scheduled earlier no longer fits once Cards are answered.
  void _syncReminder() {
    final reminders = ref.read(reminderServiceProvider);
    if (reminders == null) return;
    unawaited(reminders.sync(_settings).catchError((_) => false));
  }

  void _startTimer() {
    if (_session?.phase == ReviewPhase.card && _session?.lastReview == null) {
      _responseTime
        ..reset()
        ..start();
    } else {
      _responseTime
        ..stop()
        ..reset();
    }
  }

  /// The timer starts once the options are laid out, not when data arrives.
  void _startTimerAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startTimer();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        if (_session?.phase == ReviewPhase.card &&
            _session?.lastReview == null &&
            _session?.current != null) {
          _responseTime.start();
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _responseTime.stop();
        // Nothing moves on unseen; the user returns to the answer and Next.
        setState(() => _autoNext?.cancel());
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoNext?.cancel();
    _tapGuard?.cancel();
    _responseTime.stop();
    super.dispose();
  }

  Future<void> _select(SessionCard sessionCard, String option) async {
    final session = _session;
    if (session == null || session.lastReview != null || session.busy) return;
    if (_tapGuard?.isActive ?? false) return;

    _responseTime.stop();
    unawaited(HapticFeedback.lightImpact());

    try {
      await session.submit(option, _responseTime.elapsedMilliseconds);
      if (!mounted) return;
      // Screen reader users keep Next, so nothing moves while it is read out.
      if (_settings.autoAdvance &&
          (session.lastReview?.correct ?? false) &&
          !MediaQuery.accessibleNavigationOf(context)) {
        _autoNext = Timer(_autoNextDelay, () async {
          try {
            await _next();
            if (mounted) _tapGuard = Timer(_tapGuardTime, () {});
          } finally {
            // If the move failed, this brings Next back.
            if (mounted) setState(() {});
          }
        });
      }
      setState(() {});
      ref.invalidate(reviewCountProvider);
      _syncReminder();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).loadError)),
      );
    }
  }

  Future<void> _next() async {
    _autoNext?.cancel();
    final session = _session;
    if (session == null) return;
    await session.next();
    if (!mounted) return;
    setState(() {});
    _startTimerAfterFrame();
    ref.invalidate(reviewCountProvider);
  }

  Future<void> _nextRound() async {
    final session = _session;
    if (session == null) return;
    await session.startNextRound();
    if (!mounted) return;
    setState(() {});
    _startTimerAfterFrame();
  }

  Future<bool> _endSession() async {
    final session = _session;
    if (session != null) await session.finish();
    if (!mounted) return false;
    ref.invalidate(reviewCountProvider);
    _syncReminder();
    return true;
  }

  Future<void> _finish() async {
    if (!await _endSession()) return;
    setState(() {});
  }

  Future<void> _done() async {
    if (!await _endSession() || !mounted) return;
    _close();
  }

  /// Leaves at once; what was answered is already saved.
  void _close() => unawaited(Navigator.of(context).maybePop());

  Future<void> _report(SessionCard sessionCard, String option) async {
    final session = _session;
    if (session == null || _reporting) return;
    final fill = ref.read(fillDecoyPoolsProvider);
    if (fill == null) return;

    setState(() => _autoNext?.cancel());
    _reporting = true;
    try {
      final now = DateTime.now();
      await fill.reportBad(
        entry: sessionCard.entry,
        deckId: widget.deck.id,
        answerFace: sessionCard.card.answerFace,
        item: option,
        now: now,
      );
      final upgrade = ref.read(upgradeDecoyPoolsProvider);
      if (upgrade != null) unawaited(upgrade.run(now));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).decoyReported)),
      );
      await session.reshow();
      if (!mounted) return;
      setState(() {});
      _startTimerAfterFrame();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).decoyReportError)),
      );
    } finally {
      _reporting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final fontController = ref.watch(questionFontControllerProvider);
    return ListenableBuilder(
      listenable: fontController,
      builder: (context, _) => Scaffold(
        body: SafeArea(
          left: false,
          right: false,
          bottom: false,
          child: _body(fontController.familyFor(_settings.questionFont)),
        ),
        bottomNavigationBar: _bar(),
      ),
    );
  }

  Widget _body(String? questionFamily) {
    final session = _session;
    if (_loading || _error != null || session == null) {
      return Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding:
                  PageBody.gutters(context) - const EdgeInsets.only(left: 12),
              child: CloseReviewButton(onPressed: _close),
            ),
          ),
          Expanded(
            child: switch (_error) {
              final error? when !_loading => LoadError(
                error: error,
                stackTrace: _stackTrace,
                onRetry: _start,
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      );
    }

    return switch (session.phase) {
      ReviewPhase.card when session.current != null => QuestionView(
        sessionCard: session.current!,
        review: session.lastReview,
        afterWrong: session.afterWrong,
        questionFamily: questionFamily,
        round: (
          number: session.roundNo,
          results: session.roundResults,
          pending: session.roundPending,
        ),
        correctCards: session.correctCards,
        dueTotal: session.dueTotal,
        onSelect: (option) => _select(session.current!, option),
        onReport: (option) => _report(session.current!, option),
        onNext: (_autoNext?.isActive ?? false) ? null : _next,
        onClose: _close,
      ),
      ReviewPhase.recap when session.recap != null => RecapView(
        recap: session.recap!,
        questionFamily: questionFamily,
        onFinish: _finish,
      ),
      _ when session.endReason == ReviewEndReason.ended => FinishView(
        deck: widget.deck,
        totals: session.totals,
        missed: session.missed,
        questionFamily: questionFamily,
      ),
      _ => NothingToReview(reason: session.endReason),
    };
  }

  /// A question carries its own bar, which its red sheet lands on.
  Widget? _bar() {
    final session = _session;
    if (_loading || _error != null || session == null) return null;
    if (session.phase == ReviewPhase.card && session.current != null) {
      return null;
    }

    final l10n = AppLocalizations.of(context);
    const arrow = Icon(Icons.arrow_forward);
    final recap = session.recap;
    return ActionBar([
      if (recap != null && !recap.last)
        ActionBarItem(
          label: l10n.nextRound,
          onPressed: _nextRound,
          primary: true,
          trailing: arrow,
        )
      // One Round has already shown all there is to see.
      else if (recap != null && recap.roundNo > 1)
        ActionBarItem(
          label: l10n.sessionResults,
          onPressed: _finish,
          primary: true,
          trailing: arrow,
        )
      else
        ActionBarItem(
          key: const Key('review.done'),
          label: l10n.doneReview,
          onPressed: _done,
          primary: true,
        ),
    ]);
  }
}

/// Long enough to see the answer uncovered and circled.
const _autoNextDelay = Duration(milliseconds: 800);

/// Shorter than anyone needs to read a new Card.
const _tapGuardTime = Duration(milliseconds: 300);
