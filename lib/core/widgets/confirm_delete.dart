import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/theme.dart';
import 'action_bar.dart';
import 'page_body.dart';
import 'red_sheet.dart';

/// Lays a red sheet over the page before [name] is deleted for good. [action]
/// labels the button that does it, and [nameStyle] sets a study word's font.
Future<bool> confirmDelete(
  BuildContext context, {
  required String name,
  required String body,
  required String action,
  TextStyle? nameStyle,
}) async {
  // Or closing the sheet would open the keyboard again.
  FocusManager.instance.primaryFocus?.unfocus();
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99030512),
    elevation: 0,
    shape: const RoundedRectangleBorder(),
    // The sheet reaches the screen's edges on wide screens too.
    constraints: const BoxConstraints(),
    isScrollControlled: true,
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (context) => _DeleteSheet(
      name: name,
      body: body,
      action: action,
      nameStyle: nameStyle,
    ),
  );
  return confirmed ?? false;
}

class _DeleteSheet extends StatelessWidget {
  const _DeleteSheet({
    required this.name,
    required this.body,
    required this.action,
    required this.nameStyle,
  });

  final String name;
  final String body;
  final String action;
  final TextStyle? nameStyle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSheet = context.semanticColors.onSheet;
    final title = AppLocalizations.of(context).deleteTitle(name);
    final at = title.lastIndexOf(name);

    return Theme(
      // On red, the main action is paper in both themes.
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          surface: Colors.transparent,
          onSurface: onSheet,
          primary: const Color(0xFFE9E6DE),
          onPrimary: const Color(0xFF141B3C),
          outlineVariant: Colors.transparent,
        ),
      ),
      child: ConstrainedBox(
        // A safe area would also keep the sheet off the sides.
        constraints: BoxConstraints(
          maxHeight:
              MediaQuery.sizeOf(context).height -
              MediaQueryData.fromView(View.of(context)).padding.top,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Larger than the screen, so that its tilt bares no corner.
            Positioned(
              left: -40,
              top: 24,
              right: -40,
              bottom: -60,
              child: RedSheet(
                degrees: -2 * min(1, 470 / (MediaQuery.sizeOf(context).width)),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    padding: PageBody.gutters(context)
                        .copyWith(top: 60, bottom: 40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: title.substring(0, at)),
                                TextSpan(text: name, style: nameStyle),
                                TextSpan(
                                  text: title.substring(at + name.length),
                                ),
                              ],
                            ),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: onSheet,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          body,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: onSheet,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ActionBar([
                  ActionBarItem(
                    label: MaterialLocalizations.of(context).cancelButtonLabel,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  ActionBarItem(
                    key: const Key('delete.confirm'),
                    label: action,
                    primary: true,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ]),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
