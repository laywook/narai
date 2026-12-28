import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/action_bar.dart';
import '../../../core/widgets/answer_oval.dart';
import '../../../core/widgets/dictionary_banner.dart';
import '../../../core/widgets/page_body.dart';
import '../../dictionary/domain/dictionary_status.dart';
import '../domain/deck.dart';
import 'providers.dart';

/// Names a new Deck and sets its Gloss Language for good. As the [first] one
/// it is the home page of an app without Decks.
class CreateDeckScreen extends ConsumerStatefulWidget {
  const CreateDeckScreen({super.key, this.first = false});

  final bool first;

  @override
  ConsumerState<CreateDeckScreen> createState() => _CreateDeckScreenState();
}

class _CreateDeckScreenState extends ConsumerState<CreateDeckScreen> {
  final _name = TextEditingController();
  GlossLanguage? _tapped;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save(GlossLanguage language) async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(deckRepositoryProvider)
          .create(name: _name.text, language: language, now: DateTime.now());
      if (!mounted) return;
      if (widget.first) {
        ref.invalidate(decksProvider);
      } else {
        Navigator.of(context).maybePop();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.deckSaveError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final quiet = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final nameStyle = theme.textTheme.headlineSmall?.copyWith(
      fontSize: 29,
      height: 38 / 29,
      locale: const Locale('ja'),
    );
    final language =
        _tapped ??
        GlossLanguage.values.byName(
          Localizations.localeOf(context).languageCode,
        );
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (widget.first)
            // A new phone may import a backup instead.
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: SettingsButton(),
            ),
        ],
      ),
      body: PageBody(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.first) const DictionaryBanner(),
              PageTitle(widget.first ? l10n.firstDeckTitle : l10n.createDeck),
              if (widget.first) const _WhileDownloading(),
              const SizedBox(height: 34),
              TextField(
                key: const Key('deck.name'),
                controller: _name,
                autofocus: !widget.first,
                onChanged: (_) => setState(() {}),
                style: nameStyle,
                decoration: InputDecoration(
                  labelText: l10n.deckName,
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  // A floating label is drawn at three quarters of its size.
                  floatingLabelStyle: quiet?.copyWith(fontSize: 20),
                  hintText: l10n.deckNameHint,
                  hintStyle: nameStyle?.copyWith(color: quiet?.color),
                ),
              ),
              const SizedBox(height: 34),
              Text(l10n.glossLanguage, style: quiet),
              const SizedBox(height: 8),
              OvalChoices(
                name: 'deck.language',
                minHeight: 72,
                selected: language,
                onSelected: (language) => setState(() => _tapped = language),
                options: {
                  for (final (language, name) in [
                    (GlossLanguage.id, l10n.languageIndonesian),
                    (GlossLanguage.en, l10n.languageEnglish),
                  ])
                    language: Text(
                      name,
                      style: theme.textTheme.bodyLarge?.copyWith(fontSize: 21),
                    ),
                },
              ),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Text(l10n.deckLanguageLocked, style: quiet),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AboveKeyboard(
        child: ActionBar([
          ActionBarItem(
            key: const Key('deck.save'),
            label: l10n.createDeck,
            primary: true,
            onPressed: _saving || _name.text.trim().isEmpty
                ? null
                : () => _save(language),
          ),
        ]),
      ),
    );
  }
}

/// Says that words can be added already, while that is not obvious.
class _WhileDownloading extends ConsumerWidget {
  const _WhileDownloading();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final dictionary = ref.watch(dictionaryServiceProvider);
    return StreamBuilder<DictionaryStatus>(
      initialData: dictionary?.status,
      stream: dictionary?.changes,
      builder: (context, snapshot) => switch (snapshot.data) {
        DictionaryChecking() || DictionaryDownloading() => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            AppLocalizations.of(context).firstDeckHelp,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

/// Opens Settings from either of the app's home pages.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    key: const Key('deck.settings'),
    tooltip: AppLocalizations.of(context).settings,
    iconSize: 27,
    icon: const Icon(Icons.settings_outlined),
    onPressed: () => Navigator.of(context).pushNamed(Routes.settings),
  );
}
