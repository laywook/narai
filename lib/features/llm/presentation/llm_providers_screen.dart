import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/action_bar.dart';
import '../../../core/widgets/ai_consent_dialog.dart';
import '../../../core/widgets/answer_oval.dart';
import '../../../core/widgets/form_row.dart';
import '../../../core/widgets/page_body.dart';
import '../domain/llm.dart';
import 'labels.dart';
import 'llm_provider_form_screen.dart';
import 'llm_routes_screen.dart';
import 'providers.dart';

/// The LLM Providers in the order they are tried, with what each used today.
class LlmProvidersScreen extends ConsumerWidget {
  const LlmProvidersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final providers = ref.watch(llmProvidersProvider);

    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: ActionBar([
        ActionBarItem(
          key: const Key('llm.add'),
          label: l10n.addProvider,
          primary: true,
          onPressed: () => _openForm(context, ref),
        ),
      ]),
      body: PageBody(
        child: providers.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(llmProvidersProvider),
              child: Text(l10n.retry),
            ),
          ),
          data: (providers) => _list(context, ref, providers),
        ),
      ),
    );
  }

  Widget _list(
    BuildContext context,
    WidgetRef ref,
    List<LlmProvider> providers,
  ) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final quiet = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final active = providers.where((provider) => provider.enabled).toList();
    BorderSide line(bool strong) => strong
        ? BorderSide(color: theme.colorScheme.onSurface, width: 2)
        : BorderSide(color: theme.colorScheme.outlineVariant);

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      children: [
        PageTitle(l10n.llmProviders),
        const SizedBox(height: 6),
        Text(
          providers.isEmpty ? l10n.llmProvidersEmpty : l10n.providersHelp,
          style: quiet,
        ),
        const SizedBox(height: 20),
        for (final (index, provider) in providers.indexed)
          Container(
            padding: const EdgeInsets.only(top: 20, bottom: 10),
            decoration: BoxDecoration(border: Border(top: line(index == 0))),
            child: _ProviderSection(
              provider: provider,
              number: provider.enabled ? active.indexOf(provider) + 1 : null,
              onTest: () => _test(context, ref, provider),
              onEdit: () => _openForm(context, ref, provider),
              onConsent: () => provider.aiConsented
                  ? _revokeConsent(context, ref, provider)
                  : _grantConsent(context, ref, provider),
            ),
          ),
        if (providers.isNotEmpty)
          DecoratedBox(
            decoration: BoxDecoration(border: Border(top: line(true))),
            child: FormRow(
              key: const Key('llm.routes'),
              label: l10n.taskRouting,
              value: ref.watch(llmRoutesProvider).value?.isEmpty ?? false
                  ? l10n.routeAutomatic
                  : null,
              minHeight: 62,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LlmRoutesScreen(),
                ),
              ),
            ),
          ),
        const SizedBox(height: 14),
        Text(l10n.providersPrivacy, style: quiet),
      ],
    );
  }

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, [
    LlmProvider? provider,
  ]) async {
    final saved = await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => LlmProviderFormScreen(provider: provider),
      ),
    );
    if (saved ?? false) {
      // New settings may fix what failed, so nothing waits out its backoff.
      await ref.read(decoyRepositoryProvider)?.clearRetryWaits();
    }
    ref.invalidate(llmProvidersProvider);
    ref.invalidate(providerUsageProvider);
    _upgradeFallbackDecoys(ref);
  }

  void _upgradeFallbackDecoys(WidgetRef ref) {
    final upgrade = ref.read(upgradeDecoyPoolsProvider);
    if (upgrade != null) unawaited(upgrade.run(DateTime.now()));
  }

  Future<void> _test(
    BuildContext context,
    WidgetRef ref,
    LlmProvider provider,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final id = provider.id;
    final key = id == null
        ? null
        : await ref.read(llmKeyStoreProvider).read(id);
    if (key == null || key.trim().isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.noApiKey)));
      return;
    }
    if (!context.mounted) return;
    if (!provider.aiConsented && id != null) {
      if (!await confirmAiConsent(context, provider: provider.label)) return;
      if (!context.mounted) return;
      await ref.read(llmRepositoryProvider).setConsent(id, true);
      ref.invalidate(llmProvidersProvider);
    }
    try {
      final response = await ref
          .read(llmConnectionTesterProvider)
          .test(provider, key);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.connectionOk(response.text))),
      );
    } on LlmFailure catch (failure) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.connectionFailed(failure.message))),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.connectionFailed(l10n.retry))),
      );
    }
  }

  Future<void> _grantConsent(
    BuildContext context,
    WidgetRef ref,
    LlmProvider provider,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final id = provider.id;
    if (id == null) return;
    if (!await confirmAiConsent(context, provider: provider.label)) return;
    if (!context.mounted) return;
    await ref.read(llmRepositoryProvider).setConsent(id, true);
    ref.invalidate(llmProvidersProvider);
    messenger.showSnackBar(SnackBar(content: Text(l10n.aiConsentGranted)));
    _upgradeFallbackDecoys(ref);
  }

  Future<void> _revokeConsent(
    BuildContext context,
    WidgetRef ref,
    LlmProvider provider,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final id = provider.id;
    if (id == null) return;
    await ref.read(llmRepositoryProvider).setConsent(id, false);
    if (!context.mounted) return;
    ref.invalidate(llmProvidersProvider);
    messenger.showSnackBar(SnackBar(content: Text(l10n.aiConsentRevoked)));
  }
}

class _ProviderSection extends ConsumerWidget {
  const _ProviderSection({
    required this.provider,
    required this.number,
    required this.onTest,
    required this.onEdit,
    required this.onConsent,
  });

  final LlmProvider provider;

  /// Its turn when AI is asked; null when it is disabled.
  final int? number;
  final VoidCallback onTest;
  final VoidCallback onEdit;
  final VoidCallback onConsent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final id = provider.id;
    // A route can send a task to this provider with another, unpriced model.
    final routes = ref.watch(llmRoutesProvider).value ?? const <LlmRoute>[];
    final priced =
        provider.hasKnownPrice &&
        routes.every(
          (route) =>
              route.providerId != id ||
              provider.copyWith(defaultModel: route.model).hasKnownPrice,
        );
    final usage = id == null
        ? const <LlmTaskUsage>[]
        : ref.watch(providerUsageProvider(id)).value;
    final problem = !provider.enabled
        ? l10n.providerInactive
        : !provider.aiConsented
        ? l10n.providerNotAllowed
        : null;
    Widget action(String label, VoidCallback onPressed) => TextButton(
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        textStyle: theme.textTheme.labelLarge?.copyWith(
          fontSize: 16,
          decoration: TextDecoration.underline,
        ),
      ),
      onPressed: onPressed,
      child: Text(label, semanticsLabel: '$label: ${provider.label}'),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 52,
          child: switch (number) {
            null => null,
            final number => Align(
              alignment: AlignmentDirectional.centerStart,
              child: Semantics(
                label: l10n.providerOrder(number),
                excludeSemantics: true,
                child: AnswerOval(
                  filled: provider.aiConsented,
                  label: '$number',
                ),
              ),
            ),
          },
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  provider.label,
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              Text(
                provider.model,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              if (problem != null)
                Text(problem, style: theme.textTheme.bodyLarge),
              if (!priced && provider.dailyCostCap != null)
                Text(
                  l10n.costCapUnchecked,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              if (usage != null)
                _Usage(
                  provider: provider,
                  priced: priced,
                  usage: usage,
                  // Next to the reason it is unused, a zero says nothing.
                  hideUnused: problem != null,
                ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 22,
                children: [
                  if (provider.aiConsented)
                    action(l10n.testConnection, onTest)
                  else
                    action(l10n.grantAiConsent, onConsent),
                  action(l10n.edit, onEdit),
                  if (provider.aiConsented)
                    action(l10n.revokeAiConsent, onConsent),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Usage extends StatelessWidget {
  const _Usage({
    required this.provider,
    required this.priced,
    required this.usage,
    required this.hideUnused,
  });

  final LlmProvider provider;
  final bool priced;
  final List<LlmTaskUsage> usage;
  final bool hideUnused;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tokens = usage.fold(
      LlmTokenUsage.zero,
      (sum, row) => sum + row.usage,
    );
    if (tokens.total == 0 && hideUnused) return const SizedBox.shrink();

    final number = NumberFormat.decimalPattern(l10n.localeName);
    final dollars = NumberFormat.currency(
      locale: l10n.localeName,
      symbol: r'$',
      decimalDigits: 2,
    );
    final total = number.format(tokens.total);
    final cost = estimateCost(provider, tokens);
    final used = [
      for (final row in usage)
        if (row.usage.total > 0)
          '${taskLabel(row.task, l10n)} ${number.format(row.usage.total)}',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          !priced || cost == 0
              ? l10n.usageTokensToday(total)
              : cost < 0.01
              ? l10n.usageTodayUnder(total, dollars.format(0.01))
              : l10n.usageToday(total, dollars.format(cost)),
          style: theme.textTheme.bodyLarge,
        ),
        if (used.isNotEmpty)
          Text(
            [
              used.first,
              for (final row in used.skip(1)) row.toLowerCase(),
            ].join(', '),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if (provider.isOverCap(tokens))
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              l10n.dailyCapReached,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}
