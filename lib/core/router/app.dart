import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/deck/domain/deck.dart';
import '../../features/deck/presentation/create_deck_screen.dart';
import '../../features/deck/presentation/deck_list_screen.dart';
import '../../features/deck/presentation/deck_screen.dart';
import '../../features/deck/presentation/deck_settings_screen.dart';
import '../../features/dictionary/domain/dictionary_status.dart';
import '../../features/dictionary/presentation/attribution_screen.dart';
import '../../features/dictionary/presentation/dictionary_pack_screen.dart';
import '../../features/llm/presentation/llm_providers_screen.dart';
import '../../features/note/presentation/edit_entry_screen.dart';
import '../../features/note/presentation/insert_screen.dart';
import '../../features/review/presentation/review_screen.dart';
import '../../features/settings/domain/settings.dart';
import '../../features/settings/presentation/providers.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/settings/presentation/welcome_screen.dart';
import '../di/providers.dart';
import '../diagnostics/report_problem_screen.dart';
import '../l10n/app_localizations.dart';
import '../theme/theme.dart';
import 'routes.dart';

/// For [MaterialApp.localeListResolutionCallback].
Locale resolveAppLocale(List<Locale>? phone, Iterable<Locale> supported) =>
    Locale(
      AppLanguage.ofPhone([
        for (final locale in phone ?? const <Locale>[]) locale.languageCode,
      ]).name,
    );

class NaraiApp extends ConsumerWidget {
  const NaraiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: const [Locale('id'), Locale('en')],
      locale: switch (settings.language) {
        final language? => Locale(language.name),
        null => null,
      },
      localeListResolutionCallback: resolveAppLocale,
      theme: naraiLightTheme(),
      darkTheme: naraiDarkTheme(),
      themeMode: switch (settings.theme) {
        ThemeSetting.system => ThemeMode.system,
        ThemeSetting.light => ThemeMode.light,
        ThemeSetting.dark => ThemeMode.dark,
      },
      // Pages without an app bar still need readable status bar icons.
      builder: (context, child) {
        final brightness = Theme.of(context).brightness;
        return AnnotatedRegion(
          value: SystemUiOverlayStyle(
            statusBarBrightness: brightness,
            statusBarIconBrightness: brightness == Brightness.dark
                ? Brightness.light
                : Brightness.dark,
          ),
          child: child!,
        );
      },
      home: const _Home(),
      routes: naraiRoutes(),
    );
  }
}

/// Asks for a language and a Dictionary Pack once, then stays on the Deck list.
class _Home extends ConsumerWidget {
  const _Home();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider).value;
    final dictionary = ref.watch(dictionaryServiceProvider);
    if (dictionary == null) return const DeckListScreen();
    return StreamBuilder<DictionaryStatus>(
      stream: dictionary.changes,
      builder: (context, _) {
        if (dictionary.pack != null) return const DeckListScreen();
        // Until it is known whether the language is already chosen.
        if (settings == null) return const Scaffold();
        return _FirstLaunch(languageChosen: settings.language != null);
      },
    );
  }
}

/// The two pages before the Deck list. They have a navigator of their own, so
/// that a launch can start on the second and still go back to the first.
class _FirstLaunch extends StatefulWidget {
  const _FirstLaunch({required this.languageChosen});

  /// Whether an earlier launch got past the first page.
  final bool languageChosen;

  @override
  State<_FirstLaunch> createState() => _FirstLaunchState();
}

class _FirstLaunchState extends State<_FirstLaunch> {
  final _navigator = GlobalKey<NavigatorState>();
  late bool _languageDone = widget.languageChosen;

  @override
  Widget build(BuildContext context) => NavigatorPopHandler(
    onPopWithResult: (_) => _navigator.currentState!.maybePop(),
    child: Navigator(
      key: _navigator,
      pages: [
        MaterialPage(
          child: WelcomeScreen(
            onDone: () => setState(() => _languageDone = true),
          ),
        ),
        if (_languageDone) const MaterialPage(child: DictionaryPackScreen()),
      ],
      onDidRemovePage: (_) => _languageDone = false,
    ),
  );
}

Deck _deckArgument(BuildContext context) =>
    ModalRoute.of(context)!.settings.arguments as Deck;

Map<String, WidgetBuilder> naraiRoutes() => {
  Routes.deck: (context) => DeckScreen(deck: _deckArgument(context)),
  Routes.createDeck: (_) => const CreateDeckScreen(),
  Routes.deckSettings: (context) =>
      DeckSettingsScreen(deck: _deckArgument(context)),
  Routes.insert: (context) => InsertScreen(deck: _deckArgument(context)),
  Routes.editEntry: (context) {
    final arguments =
        ModalRoute.of(context)!.settings.arguments as EditEntryArguments;
    return EditEntryScreen(deck: arguments.deck, entry: arguments.entry);
  },
  Routes.review: (context) => ReviewScreen(deck: _deckArgument(context)),
  Routes.attribution: (_) => const AttributionScreen(),
  Routes.llmProviders: (_) => const LlmProvidersScreen(),
  Routes.dictionaryPack: (_) => const DictionaryPackScreen(),
  Routes.reportProblem: (_) => const ReportProblemScreen(),
  Routes.settings: (_) => const SettingsScreen(),
};
