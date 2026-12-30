import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../diagnostics/crash_reporting.dart';
import '../diagnostics/report_problem_screen.dart';
import '../l10n/app_localizations.dart';

/// Offers a retry and a problem report in place of what failed to load.
class LoadError extends StatefulWidget {
  const LoadError({
    super.key,
    required this.error,
    required this.stackTrace,
    required this.onRetry,
  });

  final Object error;
  final StackTrace? stackTrace;
  final VoidCallback onRetry;

  @override
  State<LoadError> createState() => _LoadErrorState();
}

class _LoadErrorState extends State<LoadError> {
  @override
  void initState() {
    super.initState();
    // Here rather than in build, which can run many times for one failure.
    unawaited(reportHandledError(widget.error, widget.stackTrace));
  }

  void _report() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ReportProblemScreen(
        error: widget.error,
        stackTrace: widget.stackTrace,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 40,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.loadError,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: widget.onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('loadError.report'),
              onPressed: _report,
              child: Text(l10n.reportProblem),
            ),
          ],
        ),
      ),
    );
  }
}
