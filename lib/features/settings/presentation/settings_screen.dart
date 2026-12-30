import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/question_font.dart';
import '../../../core/widgets/answer_oval.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/form_row.dart';
import '../../../core/widgets/measure_text.dart';
import '../../../core/widgets/number_stepper.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/section_header.dart';
import '../../deck/presentation/providers.dart';
import '../../dictionary/domain/dictionary_status.dart';
import '../../llm/presentation/providers.dart';
import '../../review/presentation/providers.dart';
import '../domain/backup.dart';
import '../domain/settings.dart';
import 'providers.dart';

/// Global settings: appearance, reviews, the reminder and backup. Every change
/// applies at once.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  /// Outlives this page, which a typed number may be closing as it applies.
  late final ProviderContainer _container;

  AppSettings? _settings;
  bool _loadFailed = false;
  Future<void> _saving = Future<void>.value();
  bool _backupBusy = false;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    _load();
  }

  Future<void> _load() async {
    AppSettings? settings;
    try {
      settings = await _container.read(settingsRepositoryProvider).load();
    } catch (_) {
      // Never show defaults instead: the next change would save them.
    }
    if (!mounted) return;
    setState(() {
      _settings = settings;
      _loadFailed = settings == null;
    });
  }

  /// [turnedOn] is set when this change turns the reminder on.
  void _change(AppSettings settings, {bool turnedOn = false}) {
    setState(() => _settings = settings);
    _saving = _saving.then((_) => _save(settings, turnedOn));
  }

  Future<void> _save(AppSettings settings, bool turnedOn) async {
    try {
      await _container.read(settingsRepositoryProvider).save(settings);
    } catch (_) {
      if (!mounted) return;
      _showMessage(AppLocalizations.of(context).settingsSaveError);
      return _load();
    }
    _container.invalidate(appSettingsProvider);
    // The limits decide how many Cards are due.
    _container.invalidate(decksProvider);
    unawaited(_planReminder(settings, askToNotify: turnedOn));
  }

  /// With [askToNotify], the phone may ask to allow notifications, and a
  /// refusal turns the reminder back off.
  Future<void> _planReminder(
    AppSettings settings, {
    required bool askToNotify,
  }) async {
    var allowed = true;
    try {
      final reminders = _container.read(reminderServiceProvider);
      if (reminders != null) {
        allowed = await reminders.sync(
          settings,
          requestPermission: askToNotify,
        );
      }
    } catch (_) {
      // Best effort: the settings themselves are saved.
    }
    if (!askToNotify || allowed || !mounted) return;
    _change(_settings!.copyWith(reminderEnabled: false));
    _showMessage(AppLocalizations.of(context).reminderRefused);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _exportBackup() async {
    setState(() => _backupBusy = true);
    try {
      final contents = await ref.read(backupRepositoryProvider).export();
      final saved = await ref
          .read(backupFileStoreProvider)
          .save('narai-backup.json', contents);
      if (!mounted) return;
      if (saved) _showMessage(AppLocalizations.of(context).backupExported);
    } catch (_) {
      if (!mounted) return;
      _showMessage(AppLocalizations.of(context).backupExportError);
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _importBackup() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmOnRedSheet(
      context,
      title: l10n.backupImportConfirmTitle,
      body: l10n.backupImportConfirmBody,
      action: l10n.importBackup,
    );
    if (!confirmed || !mounted) return;

    setState(() => _backupBusy = true);
    try {
      final contents = await ref.read(backupFileStoreProvider).read();
      if (contents == null) return;
      final oldProviderIds = await _providerIds();
      final language = _settings?.language;
      await ref.read(backupRepositoryProvider).import(contents);
      // Backups older than the language setting do not have one to restore.
      final stored = ref.read(settingsRepositoryProvider);
      final restored = await stored.load();
      if (restored.language == null && language != null) {
        await stored.save(restored.copyWith(language: language));
      }
      await _clearKeys({...oldProviderIds, ...await _providerIds()});
      if (!mounted) return;
      ref.invalidate(appSettingsProvider);
      ref.invalidate(decksProvider);
      ref.invalidate(deckProvider);
      ref.invalidate(entriesProvider);
      ref.invalidate(reviewCountProvider);
      ref.invalidate(llmProvidersProvider);
      ref.invalidate(llmRoutesProvider);
      ref.invalidate(providerUsageProvider);
      await _load();
      if (!mounted) return;
      _showMessage(AppLocalizations.of(context).backupImported);
      if (_settings case final settings?) {
        unawaited(
          _planReminder(settings, askToNotify: settings.reminderEnabled),
        );
      }
    } on BackupException catch (error) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      _showMessage(switch (error.error) {
        BackupError.invalidFile => l10n.backupInvalidFile,
        BackupError.unsupportedSchemaVersion => l10n.backupVersionMismatch(
          error.foundVersion ?? 0,
          error.supportedVersion ?? 0,
        ),
      });
    } catch (_) {
      if (!mounted) return;
      _showMessage(AppLocalizations.of(context).backupImportError);
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<Set<int>> _providerIds() async {
    try {
      final providers = await ref.read(llmRepositoryProvider).providers();
      return providers.map((provider) => provider.id).whereType<int>().toSet();
    } catch (_) {
      return const {};
    }
  }

  /// Provider ids are restored from the backup, so old device keys must not
  /// stay attached to rows that may now describe another provider.
  Future<void> _clearKeys(Set<int> providerIds) async {
    if (providerIds.isEmpty) return;
    try {
      final keys = ref.read(llmKeyStoreProvider);
      for (final id in providerIds) {
        await keys.delete(id);
      }
    } catch (_) {
      // Best effort: a test or preview may not wire secure storage.
    }
  }

  Future<void> _pickReminderTime(AppSettings settings) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _parseTime(settings.reminderTime),
    );
    if (picked == null || !mounted) return;
    _change(_settings!.copyWith(reminderTime: _formatTime(picked)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = _settings;
    if (settings == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.settings)),
        body: Center(
          child: _loadFailed
              ? TextButton(onPressed: _load, child: Text(l10n.retry))
              : const CircularProgressIndicator(),
        ),
      );
    }

    // Leaving mid-import would skip the refresh and leave old data on screen.
    return PopScope(
      canPop: !_backupBusy,
      child: Scaffold(
        appBar: AppBar(),
        body: PageBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            children: [
              PageTitle(l10n.settings),
              ..._appearance(settings),
              ..._reviews(settings),
              const SizedBox(height: 14),
              const _StrongLine(),
              ..._more(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _appearance(AppSettings settings) {
    final l10n = AppLocalizations.of(context);
    final font = ref.watch(questionFontControllerProvider);
    return [
      SectionHeader(l10n.questionFont),
      const _StrongLine(),
      // The samples change once Mincho is downloaded.
      ListenableBuilder(
        listenable: font,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Choices(
              name: 'settings.questionFont',
              options: {
                QuestionFont.mincho: l10n.questionFontMincho,
                QuestionFont.gothic: l10n.questionFontGothic,
                QuestionFont.textbook: l10n.questionFontTextbook,
              },
              selected: settings.questionFont,
              sample: (option) => ExcludeSemantics(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'きさ',
                    softWrap: false,
                    style: studyTextStyle(
                      font.familyFor(option),
                      size: 46,
                      line: 58,
                    ),
                  ),
                ),
              ),
              onSelected: (option) =>
                  _change(_settings!.copyWith(questionFont: option)),
            ),
            const Divider(height: 1),
            if (!font.minchoLoaded &&
                settings.questionFont == QuestionFont.mincho)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  l10n.questionFontPending,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
      SectionHeader(
        l10n.theme,
        padding: const EdgeInsets.only(top: 18, bottom: 6),
      ),
      _Choices(
        name: 'settings.theme',
        options: {
          ThemeSetting.system: l10n.themeSystem,
          ThemeSetting.dark: l10n.themeDark,
          ThemeSetting.light: l10n.themeLight,
        },
        selected: settings.theme,
        onSelected: (option) => _change(_settings!.copyWith(theme: option)),
      ),
      SectionHeader(
        l10n.appLanguage,
        padding: const EdgeInsets.only(top: 18, bottom: 6),
      ),
      _Choices(
        name: 'settings.language',
        // Each in its own language, for whoever cannot read the current one.
        options: const {
          AppLanguage.id: 'Bahasa Indonesia',
          AppLanguage.en: 'English',
        },
        selected: AppLanguage.values.byName(
          Localizations.localeOf(context).languageCode,
        ),
        onSelected: (option) => _change(_settings!.copyWith(language: option)),
      ),
    ];
  }

  List<Widget> _reviews(AppSettings settings) {
    final l10n = AppLocalizations.of(context);
    final strong = Theme.of(context).textTheme.titleLarge
        ?.copyWith(fontSize: 21);
    Widget number(
      String key,
      String label,
      num value,
      AppSettings Function(num value) changed, {
      bool decimal = false,
    }) => _Lined(
      child: NumberStepper(
        fieldKey: Key(key),
        label: label,
        value: value,
        decimal: decimal,
        onChanged: (value) => _change(changed(value)),
      ),
    );

    return [
      SectionHeader(l10n.reviewAllDecks),
      const _StrongLine(),
      number(
        'settings.newEntries',
        l10n.newEntriesPerDay,
        settings.dailyNewEntries,
        (value) => _settings!.copyWith(dailyNewEntries: value.toInt()),
      ),
      number(
        'settings.reviews',
        l10n.reviewsPerDay,
        settings.dailyReviews,
        (value) => _settings!.copyWith(dailyReviews: value.toInt()),
      ),
      number(
        'settings.roundSize',
        l10n.roundSize,
        settings.roundSize,
        (value) => _settings!.copyWith(roundSize: value.toInt()),
      ),
      number(
        'settings.leechThreshold',
        l10n.leechThreshold,
        settings.leechThreshold,
        (value) => _settings!.copyWith(leechThreshold: value.toInt()),
      ),
      number(
        'settings.unlockStability',
        l10n.unlockStability,
        settings.unlockStability,
        (value) => _settings!.copyWith(unlockStability: value.toDouble()),
        decimal: true,
      ),
      PopupMenuButton<int>(
        key: const Key('settings.dayBoundary'),
        tooltip: '',
        initialValue: settings.dayBoundaryHour,
        position: PopupMenuPosition.under,
        // Any shift to the right opens the menu under the value.
        offset: const Offset(1, 0),
        onSelected: (hour) =>
            _change(_settings!.copyWith(dayBoundaryHour: hour)),
        itemBuilder: (context) => [
          for (var hour = 0; hour < 24; hour++)
            PopupMenuItem(value: hour, child: Text(_clock(context, hour))),
        ],
        child: FormRowContent(
          label: l10n.dayBoundary,
          value: _clock(context, settings.dayBoundaryHour),
          valueStyle: strong,
          trailing: null,
          minHeight: 60,
        ),
      ),
      _Lined(
        child: _SwitchRow(
          key: const Key('settings.reminder'),
          label: l10n.reminders,
          value: settings.reminderEnabled,
          onChanged: (enabled) => _change(
            _settings!.copyWith(reminderEnabled: enabled),
            turnedOn: enabled,
          ),
        ),
      ),
      if (settings.reminderEnabled)
        FormRow(
          key: const Key('settings.reminderTime'),
          label: l10n.reminderTime,
          value: _time(context, _parseTime(settings.reminderTime)),
          valueStyle: strong,
          chevron: false,
          minHeight: 60,
          onTap: () => _pickReminderTime(settings),
        ),
      _SwitchRow(
        key: const Key('settings.autoAdvance'),
        label: l10n.autoAdvance,
        help: l10n.autoAdvanceHelp,
        value: settings.autoAdvance,
        onChanged: (enabled) =>
            _change(_settings!.copyWith(autoAdvance: enabled)),
      ),
    ];
  }

  List<Widget> _more() {
    final l10n = AppLocalizations.of(context);
    void open(String route) => Navigator.of(context).pushNamed(route);
    return [
      if (ref.watch(dictionaryServiceProvider) case final dictionary?)
        _DictionaryRow(dictionary),
      FormRow(
        key: const Key('settings.llmProviders'),
        label: l10n.llmProviders,
        // The one asked first.
        value: ref
            .watch(llmProvidersProvider)
            .value
            ?.where((provider) => provider.enabled && provider.aiConsented)
            .firstOrNull
            ?.label,
        minHeight: 62,
        onTap: () => open(Routes.llmProviders),
      ),
      FormRow(
        key: const Key('settings.export'),
        label: l10n.exportBackup,
        chevron: false,
        minHeight: 62,
        onTap: _backupBusy ? null : _exportBackup,
      ),
      FormRow(
        key: const Key('settings.import'),
        label: l10n.importBackup,
        chevron: false,
        minHeight: 62,
        onTap: _backupBusy ? null : _importBackup,
      ),
      if (_backupBusy)
        const LinearProgressIndicator(key: Key('settings.backupProgress')),
      FormRow(
        key: const Key('settings.reportProblem'),
        label: l10n.reportProblem,
        minHeight: 62,
        onTap: () => open(Routes.reportProblem),
      ),
      FormRow(
        key: const Key('settings.about'),
        label: l10n.attributionTitle,
        minHeight: 62,
        onTap: () => open(Routes.attribution),
      ),
    ];
  }
}

/// The line that opens a group.
class _StrongLine extends StatelessWidget {
  const _StrongLine();

  @override
  Widget build(BuildContext context) => Divider(
    height: 2,
    thickness: 2,
    color: Theme.of(context).colorScheme.onSurface,
  );
}

/// A row with the line that closes it.
class _Lined extends StatelessWidget {
  const _Lined({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
    ),
    child: child,
  );
}

/// One choice out of a few, side by side, or stacked when a label's longest
/// word does not fit its column.
class _Choices<T extends Enum> extends StatelessWidget {
  const _Choices({
    required this.name,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.sample,
  });

  /// Starts each option's key.
  final String name;
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Shown above each option, with a line between them.
  final Widget Function(T option)? sample;

  static const _oval = 17.0;
  static const _gap = 9.0;
  static const _gutter = 14.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyLarge!.copyWith(fontSize: 16);
    Widget choice(T option) => OvalChoice(
      key: Key('$name.${option.name}'),
      radio: true,
      selected: option == selected,
      ovalWidth: _oval,
      gap: _gap,
      above: sample?.call(option),
      onTap: () => onSelected(option),
      child: Text(options[option]!, style: style),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final room = box.maxWidth / options.length - _gutter - _oval - _gap;
        final fits = options.values.every(
          (label) => label
              .split(' ')
              .every((word) => measureText(context, word, style).width <= room),
        );
        final padding = EdgeInsets.symmetric(vertical: sample == null ? 0 : 8);
        if (!fits) {
          return Column(
            children: [
              for (final option in options.keys)
                Padding(padding: padding, child: choice(option)),
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, option) in options.keys.indexed)
                Expanded(
                  child: Container(
                    padding: padding.copyWith(left: index == 0 ? 0 : _gutter),
                    decoration: index == 0 || sample == null
                        ? null
                        : BoxDecoration(
                            border: Border(
                              left: BorderSide(
                                color: theme.colorScheme.outlineVariant,
                              ),
                            ),
                          ),
                    child: choice(option),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// A setting that is on or off, shown by an oval at the far end.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.help,
  });

  final String label;
  final String? help;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyLarge!.copyWith(fontSize: 16);
    double width(String text) => measureText(context, text, style).width;
    return MergeSemantics(
      child: Semantics(
        toggled: value,
        child: InkWell(
          onTap: () => onChanged(!value),
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              crossAxisAlignment: help == null
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: theme.textTheme.bodyLarge),
                      if (help case final help?)
                        Text(
                          help,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnswerOval(filled: value, width: 17),
                    const SizedBox(width: 9),
                    // Wide enough for both, so the oval stays put.
                    ExcludeSemantics(
                      child: SizedBox(
                        width: max(width(l10n.switchOn), width(l10n.switchOff)),
                        child: Text(
                          value ? l10n.switchOn : l10n.switchOff,
                          style: style,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Names the installed Dictionary Pack, and the one replacing it if a switch
/// is under way.
class _DictionaryRow extends StatelessWidget {
  const _DictionaryRow(this.dictionary);

  final DictionaryDownloads dictionary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StreamBuilder<DictionaryStatus>(
      stream: dictionary.changes,
      builder: (context, _) {
        final packs = {?dictionary.installedPack, ?dictionary.pack};
        return FormRow(
          key: const Key('settings.dictionaryPack'),
          label: l10n.dictionaryPackTitle,
          value: packs
              .map((pack) => l10n.dictionaryPackName(pack.name))
              .join(' → '),
          minHeight: 62,
          onTap: () => Navigator.of(context).pushNamed(Routes.dictionaryPack),
        );
      },
    );
  }
}

/// As the settings store it, whatever the language.
String _formatTime(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

TimeOfDay _parseTime(String value) {
  final parts = value.split(':');
  final hour = parts.length == 2 ? int.tryParse(parts[0]) : null;
  final minute = parts.length == 2 ? int.tryParse(parts[1]) : null;
  if (hour == null || minute == null || hour > 23 || minute > 59) {
    return const TimeOfDay(hour: 8, minute: 0);
  }
  return TimeOfDay(hour: hour, minute: minute);
}

String _time(BuildContext context, TimeOfDay time) =>
    MaterialLocalizations.of(context)
        .formatTimeOfDay(time, alwaysUse24HourFormat: true);

String _clock(BuildContext context, int hour) =>
    _time(context, TimeOfDay(hour: hour, minute: 0));
