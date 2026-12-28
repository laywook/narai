import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/dictionary/domain/dictionary_status.dart';
import '../di/providers.dart';
import '../l10n/app_localizations.dart';

/// The [DictionaryDownloadBanner] wired to the running download service.
class DictionaryBanner extends ConsumerWidget {
  const DictionaryBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dictionary = ref.watch(dictionaryServiceProvider);
    if (dictionary == null) return const SizedBox.shrink();
    return StreamBuilder<DictionaryStatus>(
      initialData: dictionary.status,
      stream: dictionary.changes,
      builder: (context, snapshot) => DictionaryDownloadBanner(
        status: snapshot.data ?? const DictionaryChecking(),
        onRetry: dictionary.refresh,
        onCancel: dictionary.cancel,
      ),
    );
  }
}

/// Shows the background Dictionary Pack download, its size, and the controls
/// to cancel or resume it. A ready pack renders nothing.
class DictionaryDownloadBanner extends StatelessWidget {
  const DictionaryDownloadBanner({
    super.key,
    required this.status,
    required this.onRetry,
    required this.onCancel,
  });

  final DictionaryStatus status;
  final VoidCallback onRetry;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyLarge?.copyWith(fontSize: 16);
    final decimal = NumberFormat('0.0', l10n.localeName);
    // Millions of bytes, as in the phone's own storage settings.
    String megabytes(int bytes) => decimal.format(bytes / 1000000);

    final content = switch (status) {
      DictionaryReady() => null,
      DictionaryChecking() => (
        name: 'checking',
        text: l10n.dictionaryChecking,
        action: null,
      ),
      DictionaryDownloading(:final received, :final total) => (
        name: 'downloading',
        text: l10n.dictionaryDownloading(megabytes(received), megabytes(total)),
        action: ('cancel', l10n.dictionaryCancel, onCancel),
      ),
      DictionaryUnavailable(problem: DictionaryProblem.paused) => (
        name: 'paused',
        text: l10n.dictionaryPaused,
        action: ('resume', l10n.dictionaryResume, onRetry),
      ),
      DictionaryUnavailable(problem: DictionaryProblem.notDownloaded) => (
        name: 'notDownloaded',
        text: l10n.dictionaryNotDownloaded,
        action: ('download', l10n.dictionaryDownload, onRetry),
      ),
      DictionaryUnavailable(problem: DictionaryProblem.failed) => (
        name: 'failed',
        text: l10n.dictionaryFailed,
        action: ('retry', l10n.retry, onRetry),
      ),
    };
    if (content == null) return const SizedBox.shrink();
    return Column(
      key: Key('dictionary.${content.name}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          // Large text moves the button below instead of squeezing.
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            runAlignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(content.text, style: style),
              if (content.action case (final name, final label, final onTap))
                TextButton(
                  key: Key('dictionary.$name'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    textStyle: theme.textTheme.labelLarge?.copyWith(
                      fontSize: 16,
                    ),
                  ),
                  onPressed: onTap,
                  child: Text(label),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 14,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Divider(height: 2, thickness: 2),
              if (status case DictionaryChecking() || DictionaryDownloading())
                LinearProgressIndicator(
                  value: switch (status) {
                    DictionaryDownloading(:final fraction) => fraction,
                    _ => null,
                  },
                  minHeight: 6,
                  semanticsLabel: l10n.dictionaryPackTitle,
                  color: theme.colorScheme.primary,
                  backgroundColor: Colors.transparent,
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
