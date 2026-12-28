import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/question_font.dart';
import '../../../core/widgets/action_bar.dart';
import '../../../core/widgets/answer_oval.dart';
import '../../../core/widgets/dictionary_banner.dart';
import '../../../core/widgets/page_body.dart';
import '../domain/dictionary_release.dart';
import '../domain/dictionary_status.dart';

/// Chooses the Dictionary Pack: the second page of a new install, and later
/// opened from Settings to switch.
class DictionaryPackScreen extends ConsumerStatefulWidget {
  const DictionaryPackScreen({super.key});

  @override
  ConsumerState<DictionaryPackScreen> createState() =>
      _DictionaryPackScreenState();
}

class _DictionaryPackScreenState extends ConsumerState<DictionaryPackScreen> {
  DictionaryPack? _selected;

  void _choose(DictionaryDownloads dictionary, DictionaryPack pack) {
    // The second half of a double tap on the page before, whose button sat in
    // the same place, must not choose for the user.
    if (ModalRoute.of(context)?.animation?.isCompleted == false) return;
    try {
      dictionary.choose(pack);
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).settingsSaveError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final quiet = theme.colorScheme.onSurfaceVariant;
    final dictionary = ref.watch(dictionaryServiceProvider);
    if (dictionary == null) return const SizedBox.shrink();
    return StreamBuilder<DictionaryStatus>(
      stream: dictionary.changes,
      builder: (context, _) {
        final chosen = dictionary.pack;
        final selected = _selected ?? chosen ?? DictionaryPack.n5n1;
        final installed = selected == dictionary.installedPack;
        return Scaffold(
          appBar: AppBar(),
          body: PageBody(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (chosen != null) const DictionaryBanner(),
                  PageTitle(l10n.dictionaryPackChoose),
                  const SizedBox(height: 8),
                  Text(
                    chosen == null
                        ? l10n.dictionaryPackIntro
                        : l10n.dictionaryPackSwitchHelp,
                    style: theme.textTheme.bodyLarge?.copyWith(color: quiet),
                  ),
                  const SizedBox(height: 38),
                  OvalChoices(
                    name: 'dictionaryPack',
                    // Small phones show both without scrolling far.
                    minHeight: MediaQuery.sizeOf(context).height < 740
                        ? 0
                        : 206,
                    selected: selected,
                    onSelected: (pack) => setState(() => _selected = pack),
                    options: {
                      for (final pack in DictionaryPack.values)
                        pack: _PackDetails(pack),
                    },
                  ),
                  const Divider(height: 1),
                ],
              ),
            ),
          ),
          bottomNavigationBar: ActionBar([
            ActionBarItem(
              key: const Key('dictionaryPack.confirm'),
              label: installed
                  ? l10n.dictionaryPackKeep
                  : l10n.dictionaryDownload,
              primary: true,
              trailing: installed
                  ? null
                  : Text(l10n.dictionaryPackSize(selected.name)),
              onPressed: selected == chosen
                  ? null
                  : () => _choose(dictionary, selected),
            ),
          ]),
        );
      },
    );
  }
}

/// What a Dictionary Pack holds, with a few of its words.
class _PackDetails extends StatelessWidget {
  const _PackDetails(this.pack);

  final DictionaryPack pack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.dictionaryPackName(pack.name),
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 2),
        Text(
          l10n.dictionaryPackDetails(pack.name),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            spacing: 18,
            children: [
              for (final word in switch (pack) {
                DictionaryPack.n5n1 => const ['友達', '環境', '概念'],
                DictionaryPack.full => const ['木漏れ日', '積ん読'],
              })
                Text(
                  word,
                  style: studyTextStyle(introFontFamily, size: 36, line: 44),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
