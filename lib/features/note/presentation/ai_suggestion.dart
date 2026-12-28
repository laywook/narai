import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/question_font.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/ai_consent_dialog.dart';
import '../../../core/widgets/form_row.dart';
import '../../../core/widgets/page_body.dart';
import '../../llm/domain/enrich.dart';
import '../../llm/domain/llm.dart';
import '../../settings/presentation/providers.dart';

const _suggestButton = Key('entry.suggest');
const _acceptSuggestionButton = Key('entry.acceptSuggestion');
const _suggestionCard = Key('entry.suggestion');

/// Requests an AI meaning for an Entry form and previews it. The form decides
/// what an accepted suggestion writes.
mixin AiSuggestion<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  int _request = 0;
  bool _suggesting = false;
  Enrichment? _suggestion;

  Enrichment? get suggestion => _suggestion;

  /// Drops the preview and any reply still loading. Call inside [setState].
  void clearSuggestion() {
    _request++;
    _suggestion = null;
    _suggesting = false;
  }

  Future<void> requestSuggestion(Future<Enrichment> Function() enrich) async {
    if (_suggesting) return;
    final request = ++_request;
    setState(() {
      _suggesting = true;
      _suggestion = null;
    });
    try {
      final suggestion = await enrich();
      if (!mounted || request != _request) return;
      setState(() {
        _suggesting = false;
        _suggestion = suggestion;
      });
    } on LlmFailure catch (failure) {
      if (!mounted || request != _request) return;
      setState(() => _suggesting = false);
      final id = failure.providerId;
      if (failure.kind == LlmFailureKind.consentRequired && id != null) {
        final provider = (await ref.read(llmRepositoryProvider).providers())
            .where((provider) => provider.id == id)
            .firstOrNull;
        if (!mounted || request != _request) return;
        if (provider != null &&
            await confirmAiConsent(context, provider: provider.label)) {
          await ref.read(llmRepositoryProvider).setConsent(id, true);
          if (!mounted) return;
          await requestSuggestion(enrich);
          return;
        }
      }
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      _showFailure(switch (failure.kind) {
        LlmFailureKind.capped => l10n.suggestDailyLimit,
        LlmFailureKind.noProvider ||
        LlmFailureKind.auth ||
        LlmFailureKind.invalidRequest ||
        LlmFailureKind.consentRequired => l10n.suggestSetupFailure,
        _ => l10n.suggestTemporaryFailure,
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() => _suggesting = false);
      _showFailure(AppLocalizations.of(context).suggestFailed);
    }
  }

  void _showFailure(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// The suggest button, or the preview it brought. A null [onSuggest]
  /// disables the button.
  Widget suggestionControls({
    required VoidCallback? onSuggest,
    required VoidCallback onAccept,
  }) {
    final theme = Theme.of(context);
    if (_suggestion case final suggestion?) {
      return _AiSuggestionSection(
        key: _suggestionCard,
        suggestion: suggestion,
        questionFamily: ref.watch(questionFamilyProvider),
        onAccept: onAccept,
      );
    }
    final onTap = _suggesting ? null : onSuggest;
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: InkWell(
        key: _suggestButton,
        onTap: onTap,
        child: FormRowContent(
          label: AppLocalizations.of(context).suggestWithAi,
          style: theme.textTheme.titleSmall?.copyWith(
            color: onTap == null ? theme.disabledColor : null,
          ),
          trailing: _suggesting
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _AiSuggestionSection extends StatelessWidget {
  const _AiSuggestionSection({
    super.key,
    required this.suggestion,
    required this.questionFamily,
    required this.onAccept,
  });

  final Enrichment suggestion;
  final String? questionFamily;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final line = BorderSide(color: theme.colorScheme.outlineVariant);
    // Announced, because it takes the place of the pressed button.
    final gloss = MergeSemantics(
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              suggestion.gloss,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: context.semanticColors.pen,
              ),
            ),
            Text(
              l10n.aiSuggestion,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
    final accept = FilledButton(
      key: _acceptSuggestionButton,
      onPressed: onAccept,
      child: Text(l10n.useSuggestion),
    );

    return Container(
      constraints: const BoxConstraints(minHeight: 192),
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        border: Border(top: line, bottom: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Large text moves the button below the Gloss.
          if (usesLargeText(context)) ...[
            gloss,
            const SizedBox(height: 8),
            Align(alignment: AlignmentDirectional.centerStart, child: accept),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                Expanded(child: gloss),
                accept,
              ],
            ),
          if (suggestion.example.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: _FuriganaText(
                suggestion.example,
                questionFamily: questionFamily,
              ),
            ),
          if (suggestion.translation.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                suggestion.translation,
                style: theme.textTheme.bodyLarge?.copyWith(fontSize: 16),
              ),
            ),
        ],
      ),
    );
  }
}

/// Renders Enrich's per-segment readings above the kanji they spell.
class _FuriganaText extends StatelessWidget {
  const _FuriganaText(this.segments, {required this.questionFamily});

  final List<FuriganaSegment> segments;
  final String? questionFamily;

  @override
  Widget build(BuildContext context) => Semantics(
    label: segments.map((segment) => segment.text).join(),
    child: ExcludeSemantics(
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          for (final segment in segments)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (segment.reading.isNotEmpty)
                  Text(
                    segment.reading,
                    style: studyTextStyle(
                      questionFamily,
                      size: 13,
                      line: 17,
                      color: context.semanticColors.pen,
                    ),
                  ),
                Text(
                  segment.text,
                  style: studyTextStyle(questionFamily, size: 24, line: 32),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}
