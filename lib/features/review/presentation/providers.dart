import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../settings/presentation/providers.dart';
import '../domain/build_session.dart';
import '../domain/submit_answer.dart';

final buildSessionProvider = Provider<BuildSession>(
  (ref) => BuildSession(ref.watch(studyRepositoryProvider)),
);

final submitAnswerProvider = Provider<SubmitAnswer>(
  (ref) => SubmitAnswer(
    reviews: ref.watch(reviewRepositoryProvider),
    scheduler: ref.watch(schedulerProvider),
  ),
);

final reviewCountProvider = FutureProvider<int>(
  (ref) => ref.watch(reviewRepositoryProvider).count(),
);

/// Call after Cards are deleted: the saved Review count changed, and a planned
/// reminder may count Cards that no longer exist.
void refreshAfterDelete(WidgetRef ref) {
  ref.invalidate(reviewCountProvider);
  planReminder(ref);
}

/// Call after the Cards that are due changed.
void planReminder(WidgetRef ref) {
  final reminders = ref.read(reminderServiceProvider);
  if (reminders == null) return;
  unawaited(
    ref
        .read(appSettingsProvider.future)
        .then(reminders.sync)
        .catchError((_) => false),
  );
}
