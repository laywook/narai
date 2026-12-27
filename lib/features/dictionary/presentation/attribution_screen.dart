import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/page_body.dart';

const _jmdictLinks =
    'https://www.edrdg.org/edrdg/licence.html\n'
    'https://github.com/scriptin/jmdict-simplified\n'
    'https://creativecommons.org/licenses/by-sa/4.0/';
const _jlptLinks = 'https://github.com/Bluskyo/JLPT_Vocabulary';
const _fontLinks =
    'https://github.com/googlefonts/zen-oldmincho\n'
    'https://github.com/googlefonts/zen-kakugothic\n'
    'https://github.com/fontworks-fonts/Klee\n'
    'https://github.com/googlefonts/morisawa-biz-ud-mincho\n'
    'https://openfontlicense.org';
const _appLicence =
    'Narai © 2026 Syahrul Ardiansyah, MIT License.\n'
    'https://github.com/laywook/narai';

/// Names the app's licence and those of the data, fonts and packages it uses.
class AttributionScreen extends StatelessWidget {
  const AttributionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodyMedium;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.attributionTitle)),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                // Selectable, so the links can be copied or opened.
                child: SelectionArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_appLicence, style: style),
                      const SizedBox(height: 16),
                      Text(
                        '${l10n.attributionJmdict}\n$_jmdictLinks',
                        style: style,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '${l10n.attributionJlpt}\n$_jlptLinks',
                        style: style,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '${l10n.attributionFont}\n$_fontLinks',
                        style: style,
                      ),
                      const SizedBox(height: 16),
                      Text(l10n.attributionChanges, style: style),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('attribution.licenses'),
              onPressed: () =>
                  showLicensePage(context: context, applicationName: 'Narai'),
              child: Text(
                MaterialLocalizations.of(context).viewLicensesButtonLabel,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
