import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/action_bar.dart';
import '../../../core/widgets/ai_consent_dialog.dart';
import '../../../core/widgets/answer_oval.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/page_body.dart';
import '../domain/llm.dart';
import 'labels.dart';
import 'providers.dart';

const _saveButton = Key('llm.save');
const _testButton = Key('llm.test');
const _labelField = Key('llm.label');
const _keyField = Key('llm.key');
const _modelField = Key('llm.model');
const _baseUrlField = Key('llm.baseUrl');
const _typeField = Key('llm.type');
const _tokenCapField = Key('llm.tokenCap');
const _costCapField = Key('llm.costCap');

/// Adds or edits one provider. The API key goes to secure storage only after
/// the provider row exists, so it never appears in the database.
class LlmProviderFormScreen extends ConsumerStatefulWidget {
  const LlmProviderFormScreen({super.key, this.provider});

  final LlmProvider? provider;

  @override
  ConsumerState<LlmProviderFormScreen> createState() =>
      _LlmProviderFormScreenState();
}

class _LlmProviderFormScreenState extends ConsumerState<LlmProviderFormScreen> {
  late final TextEditingController _label;
  late final TextEditingController _key;
  late final TextEditingController _model;
  late final TextEditingController _baseUrl;
  late final TextEditingController _tokenCap;
  late final TextEditingController _costCap;
  late final TextEditingController _priority;
  late LlmProviderType _type;
  late bool _enabled;
  late bool _consented;
  String? _consentedEndpoint;
  bool _hasKey = false;
  bool _saving = false;
  bool _testing = false;
  String? _testResult;
  bool _testOk = false;

  LlmProvider? get _editing => widget.provider;

  @override
  void initState() {
    super.initState();
    final provider = _editing;
    _type = provider?.type ?? LlmProviderType.deepseek;
    _label = TextEditingController(text: provider?.label ?? _type.label);
    _key = TextEditingController();
    _model = TextEditingController(
      text: provider?.defaultModel ?? _type.defaultModel,
    );
    _baseUrl = TextEditingController(text: provider?.baseUrl ?? '');
    _tokenCap = TextEditingController(
      text: provider?.dailyTokenCap?.toString() ?? '',
    );
    _costCap = TextEditingController(
      text: provider?.dailyCostCap?.toString() ?? '',
    );
    _priority = TextEditingController(text: '${provider?.priority ?? 0}');
    _enabled = provider?.enabled ?? true;
    _consented = provider?.aiConsented ?? false;
    _consentedEndpoint = provider != null && _consented
        ? _endpointKey(provider)
        : null;
    _loadKeyState();
  }

  Future<void> _loadKeyState() async {
    final id = _editing?.id;
    if (id == null) return;
    final key = await ref.read(llmKeyStoreProvider).read(id);
    if (!mounted) return;
    setState(() => _hasKey = key != null && key.trim().isNotEmpty);
  }

  @override
  void dispose() {
    _label.dispose();
    _key.dispose();
    _model.dispose();
    _baseUrl.dispose();
    _tokenCap.dispose();
    _costCap.dispose();
    _priority.dispose();
    super.dispose();
  }

  /// A dollar cap is only as good as the price it is counted with.
  bool get _hasCostCap => LlmProvider(
    type: _type,
    label: '',
    defaultModel: _model.text,
  ).hasKnownPrice;

  bool get _insecureBaseUrl =>
      _type == LlmProviderType.custom && !isSafeEndpoint(_baseUrl.text);

  LlmProvider _formProvider() => LlmProvider(
    id: _editing?.id,
    type: _type,
    label: _label.text.trim(),
    baseUrl: _type == LlmProviderType.custom ? _baseUrl.text.trim() : null,
    defaultModel: _model.text.trim(),
    priority: int.tryParse(_priority.text.trim()) ?? 0,
    enabled: _enabled,
    dailyTokenCap: _positiveInt(_tokenCap.text),
    dailyCostCap: _hasCostCap ? _positiveDouble(_costCap.text) : null,
    aiConsented: _consented,
  );

  bool _consentCoversDraft() {
    if (!_consented) return false;
    if (_consentedEndpoint == _endpointKey(_formProvider())) return true;
    _consented = false;
    _consentedEndpoint = null;
    return false;
  }

  void _resetConsent() {
    _consented = false;
    _consentedEndpoint = null;
  }

  Future<String?> _enteredOrStoredKey() async {
    final typed = _key.text.trim();
    if (typed.isNotEmpty) return typed;
    final id = _editing?.id;
    if (id == null) return null;
    final stored = await ref.read(llmKeyStoreProvider).read(id);
    return stored != null && stored.trim().isNotEmpty ? stored : null;
  }

  Future<void> _test() async {
    final l10n = AppLocalizations.of(context);
    final key = await _enteredOrStoredKey();
    if (key == null) {
      _show(l10n.noApiKey);
      return;
    }
    if (!mounted) return;
    if (_insecureBaseUrl) {
      _show(l10n.insecureBaseUrl);
      return;
    }
    if (!_consentCoversDraft()) {
      final provider = _label.text.trim().isEmpty
          ? _type.label
          : _label.text.trim();
      if (!await confirmAiConsent(context, provider: provider)) return;
      if (!mounted) return;
      _consented = true;
      _consentedEndpoint = _endpointKey(_formProvider());
    }
    setState(() {
      _testing = true;
      _testResult = null;
    });
    try {
      final response = await ref
          .read(llmConnectionTesterProvider)
          .test(_formProvider(), key);
      if (!mounted) return;
      setState(() {
        _testing = false;
        _testOk = true;
        _testResult = l10n.connectionOk(response.text);
      });
    } on LlmFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _testing = false;
        _testOk = false;
        _testResult = l10n.connectionFailed(failure.message);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _testing = false;
        _testOk = false;
        _testResult = l10n.connectionFailed(l10n.retry);
      });
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_label.text.trim().isEmpty ||
        (_type == LlmProviderType.custom && _baseUrl.text.trim().isEmpty) ||
        _model.text.trim().isEmpty ||
        ((_tokenCap.text.trim().isNotEmpty) &&
            _positiveInt(_tokenCap.text) == null) ||
        (_hasCostCap &&
            _costCap.text.trim().isNotEmpty &&
            _positiveDouble(_costCap.text) == null)) {
      _show(l10n.invalidProvider);
      return;
    }
    if (_insecureBaseUrl) {
      _show(l10n.insecureBaseUrl);
      return;
    }
    if (!_consentCoversDraft() && (_key.text.trim().isNotEmpty || _hasKey)) {
      final provider = _label.text.trim().isEmpty
          ? _type.label
          : _label.text.trim();
      if (await confirmAiConsent(context, provider: provider)) {
        _consented = true;
        _consentedEndpoint = _endpointKey(_formProvider());
      }
      if (!mounted) return;
    }
    setState(() => _saving = true);
    try {
      final draft = _formProvider();
      final saved = await ref.read(llmRepositoryProvider).saveProvider(draft);
      final id = saved.id;
      final typedKey = _key.text.trim();
      if (id != null && typedKey.isNotEmpty) {
        try {
          await ref.read(llmKeyStoreProvider).write(id, typedKey);
        } catch (_) {
          // A new provider without its key is unusable; do not leave it behind.
          if (draft.id == null) {
            await ref.read(llmRepositoryProvider).deleteProvider(id);
          }
          rethrow;
        }
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _show(l10n.providerSaveError);
    }
  }

  Future<void> _delete(LlmProvider provider) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDelete(
      context,
      name: provider.label,
      body: l10n.deleteProviderBody,
      action: l10n.deleteProvider,
    );
    if (!confirmed || !mounted) return;
    setState(() => _saving = true);
    try {
      // The key first: a failure must not leave one behind without its row.
      await ref.read(llmKeyStoreProvider).delete(provider.id!);
      await ref.read(llmRepositoryProvider).deleteProvider(provider.id!);
      if (!mounted) return;
      ref.invalidate(llmRoutesProvider);
      Navigator.of(context).pop(false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _show(l10n.deleteError);
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing == null ? l10n.addProvider : l10n.editProvider),
      ),
      bottomNavigationBar: AboveKeyboard(
        child: ActionBar([
          ActionBarItem(
            key: _saveButton,
            label: l10n.save,
            primary: true,
            onPressed: _saving ? null : _save,
          ),
        ]),
      ),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            DropdownButtonFormField<LlmProviderType>(
              isExpanded: true,
              key: _typeField,
              initialValue: _type,
              decoration: InputDecoration(labelText: l10n.providerType),
              items: [
                for (final type in LlmProviderType.values)
                  DropdownMenuItem(
                    value: type,
                    child: Text(providerTypeLabel(type, l10n)),
                  ),
              ],
              onChanged: (type) {
                if (type == null) return;
                setState(() {
                  if (type != _type) _resetConsent();
                  _type = type;
                  if (_editing == null) {
                    _label.text = type.label;
                    _model.text = type.defaultModel;
                    _baseUrl.clear();
                  }
                });
              },
            ),
            const SizedBox(height: 16),
            TextField(
              key: _labelField,
              controller: _label,
              decoration: InputDecoration(labelText: l10n.providerLabel),
            ),
            if (_type == LlmProviderType.custom) ...[
              const SizedBox(height: 16),
              TextField(
                key: _baseUrlField,
                controller: _baseUrl,
                keyboardType: TextInputType.url,
                onChanged: (_) => _resetConsent(),
                decoration: InputDecoration(
                  labelText: l10n.providerBaseUrl,
                  hintText: 'https://openrouter.ai/api/v1',
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              key: _modelField,
              controller: _model,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l10n.providerModel),
            ),
            const SizedBox(height: 16),
            TextField(
              key: _keyField,
              controller: _key,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: l10n.providerApiKey,
                helperText: _hasKey
                    ? l10n.providerApiKeySet
                    : l10n.providerApiKeyHint,
                helperMaxLines: 3,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: _tokenCapField,
              controller: _tokenCap,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.providerDailyTokenCap,
                helperText: _hasCostCap
                    ? null
                    : _editing?.dailyCostCap != null
                    ? l10n.providerCostCapRemoved
                    : l10n.providerNoCostCap,
                helperMaxLines: 3,
              ),
            ),
            if (_hasCostCap) ...[
              const SizedBox(height: 16),
              TextField(
                key: _costCapField,
                controller: _costCap,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.providerDailyCostCap,
                  helperText: l10n.providerCostCapHint,
                  helperMaxLines: 3,
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _priority,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.providerPriority),
            ),
            const SizedBox(height: 16),
            OvalChoice(
              key: const Key('llm.enabled'),
              selected: _enabled,
              ovalWidth: 24,
              gap: 14,
              onTap: () => setState(() => _enabled = !_enabled),
              child: Text(
                l10n.providerEnabled,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: _testButton,
              onPressed: _testing ? null : _test,
              icon: _testing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.wifi_tethering),
              label: Text(l10n.testConnection),
            ),
            if (_testResult case final result?) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Text(
                  result,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: _testOk ? null : Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            ],
            if (_editing case final provider?) ...[
              const SizedBox(height: 24),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const Key('llm.delete'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: context.semanticColors.pen,
                  ),
                  onPressed: _saving ? null : () => _delete(provider),
                  child: Text(l10n.deleteProvider),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

int? _positiveInt(String text) {
  final value = int.tryParse(text.trim());
  return value == null || value <= 0 ? null : value;
}

double? _positiveDouble(String text) {
  final value = double.tryParse(text.trim());
  return value == null || value <= 0 ? null : value;
}

String _endpointKey(LlmProvider provider) =>
    '${provider.type.name}:${provider.endpointBase}';
