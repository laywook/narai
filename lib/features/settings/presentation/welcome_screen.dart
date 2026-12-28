import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/question_font.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/action_bar.dart';
import '../../../core/widgets/answer_oval.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/red_sheet.dart';
import '../domain/settings.dart';
import 'providers.dart';

/// The first page of a new install: the App Language. The page itself changes
/// language with every tap, and [onDone] follows once the choice is saved.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  AppLanguage? _tapped;

  Future<void> _save(AppLanguage language, AppLocalizations l10n) async {
    try {
      final settings = ref.read(settingsRepositoryProvider);
      await settings.save((await settings.load()).copyWith(language: language));
      if (!mounted) return;
      // The next page is already in the chosen language.
      ref.invalidate(appSettingsProvider);
      await ref.read(appSettingsProvider.future);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.settingsSaveError)));
      return;
    }
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    // The phone's language, or the one saved before coming back here.
    final language =
        _tapped ??
        AppLanguage.values.byName(Localizations.localeOf(context).languageCode);
    return Localizations.override(
      context: context,
      locale: Locale(language.name),
      child: Builder(builder: (context) => _page(context, language)),
    );
  }

  Widget _page(BuildContext context, AppLanguage language) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final screen = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    // The languages must be in sight, so the word only gets the height that
    // the rest of the page, about 628, leaves over.
    final wordSize = usesLargeText(context)
        ? 64.0
        : (screen.height - 628).clamp(64.0, 152.0);
    return Scaffold(
      body: SingleChildScrollView(
        child: Stack(
          children: [
            // Larger than the screen, so that its tilt bares no corner.
            Positioned(
              left: -40,
              top: -80,
              right: -40,
              height: top + 154,
              child: RedSheet(degrees: -3 * min(1, 470 / screen.width)),
            ),
            Positioned(
              left: 0,
              top: 0,
              right: 0,
              height: top,
              child: const AnnotatedRegion(
                value: SystemUiOverlayStyle(
                  statusBarBrightness: Brightness.dark,
                  statusBarIconBrightness: Brightness.light,
                ),
                child: SizedBox.expand(),
              ),
            ),
            Padding(
              padding: PageBody.gutters(context).copyWith(top: top + 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    namesRoute: true,
                    child: Text(
                      l10n.appTitle,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: colors.onSheet,
                      ),
                    ),
                  ),
                  const SizedBox(height: 56),
                  if (screen.height >= 500) ...[
                    _Word(size: wordSize, readingColor: colors.pen),
                    const SizedBox(height: 4),
                    Text(
                      l10n.welcomeMeaning,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: colors.pen,
                      ),
                    ),
                    const SizedBox(height: 50),
                  ],
                  Text(l10n.welcomeLanguage, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 16),
                  OvalChoices(
                    name: 'welcome.language',
                    minHeight: screen.height < 740 ? 72 : 92,
                    selected: language,
                    onSelected: (language) =>
                        setState(() => _tapped = language),
                    // Each in its own language, for whoever cannot read the
                    // current one.
                    options: {
                      for (final (language, name) in const [
                        (AppLanguage.id, 'Bahasa Indonesia'),
                        (AppLanguage.en, 'English'),
                      ])
                        language: Text(
                          name,
                          style: theme.textTheme.headlineSmall,
                        ),
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: ActionBar([
        ActionBarItem(
          key: const Key('welcome.next'),
          label: l10n.welcomeNext,
          primary: true,
          trailing: const Icon(Icons.arrow_forward),
          onPressed: () => _save(language, l10n),
        ),
      ]),
    );
  }
}

/// 習い, the word Narai is named after, laid out like a Review's prompt.
class _Word extends StatelessWidget {
  const _Word({required this.size, required this.readingColor});

  final double size;
  final Color readingColor;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: MediaQuery.withNoTextScaling(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ならい',
            style: studyTextStyle(
              introFontFamily,
              size: 38,
              line: 48,
              color: readingColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '習い',
            style: studyTextStyle(introFontFamily, size: size, line: size + 8),
          ),
        ],
      ),
    ),
  );
}
