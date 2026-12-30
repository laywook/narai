import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/llm/domain/llm.dart';
import '../l10n/app_localizations.dart';
import '../widgets/action_bar.dart';
import '../widgets/page_body.dart';

const supportAddress = 'support@laywook.com';

/// Email apps can drop or refuse a long link; "Copy report" keeps everything.
const _maxEmailedDetails = 4000;

/// The technical part of a report, before the user edits it.
String describeError(Object error, StackTrace? stackTrace) => [
  // A provider's own text can repeat part of an API key.
  error is LlmFailure ? 'LlmFailure(${error.kind.name})' : '$error',
  ?stackTrace,
].join('\n');

/// Opens an email app with the report filled in.
Uri reportEmail({required String description, required String details}) {
  final shortened = details.length <= _maxEmailedDetails
      ? details
      : '${details.substring(0, _maxEmailedDetails)}\n[...]';
  final body = _reportText(description, shortened).replaceAll('\n', '\r\n');
  return Uri(
    scheme: 'mailto',
    path: supportAddress,
    // queryParameters would write spaces as "+", which email apps show.
    query:
        'subject=${Uri.encodeComponent('Narai problem report')}'
        '&body=${Uri.encodeComponent(body)}',
  );
}

String _reportText(String description, String details) => [
  description.trim(),
  details.trim(),
].where((part) => part.isNotEmpty).join('\n\n');

/// Writes a problem report that the user sends from their own email app.
/// Startup can fail before the database opens, so this needs no providers.
class ReportProblemScreen extends StatefulWidget {
  const ReportProblemScreen({
    super.key,
    this.error,
    this.stackTrace,
    this.launch = launchUrl,
  });

  /// What went wrong, when opened from an error screen.
  final Object? error;
  final StackTrace? stackTrace;
  final Future<bool> Function(Uri url) launch;

  @override
  State<ReportProblemScreen> createState() => _ReportProblemScreenState();
}

class _ReportProblemScreenState extends State<ReportProblemScreen> {
  final _description = TextEditingController();
  late final _details = TextEditingController(
    text: [
      '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      if (widget.error case final error?)
        describeError(error, widget.stackTrace),
    ].join('\n'),
  );

  @override
  void initState() {
    super.initState();
    unawaited(_addAppVersion());
  }

  @override
  void dispose() {
    _description.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _addAppVersion() async {
    try {
      final app = await PackageInfo.fromPlatform();
      if (!mounted) return;
      _details.text =
          'Narai ${app.version} (${app.buildNumber})\n${_details.text}';
    } catch (_) {
      // A report without the version is still worth sending.
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _copy() async {
    await Clipboard.setData(
      ClipboardData(text: _reportText(_description.text, _details.text)),
    );
    if (!mounted) return;
    _showMessage(AppLocalizations.of(context).reportCopied);
  }

  Future<void> _send() async {
    var opened = false;
    try {
      opened = await widget.launch(
        reportEmail(description: _description.text, details: _details.text),
      );
    } catch (_) {
      // Handled below, like a phone without an email app.
    }
    if (opened || !mounted) return;
    _showMessage(AppLocalizations.of(context).reportNoEmailApp);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final quiet = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final ready = widget.error != null || _description.text.trim().isNotEmpty;
    return Scaffold(
      appBar: AppBar(),
      body: PageBody(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageTitle(l10n.reportProblem),
              const SizedBox(height: 24),
              TextField(
                key: const Key('report.description'),
                controller: _description,
                onChanged: (_) => setState(() {}),
                minLines: 3,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.reportDescription,
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                key: const Key('report.details'),
                controller: _details,
                maxLines: null,
                autocorrect: false,
                enableSuggestions: false,
                style: theme.textTheme.bodyMedium,
                decoration: InputDecoration(labelText: l10n.reportDetails),
              ),
              const SizedBox(height: 12),
              Text(l10n.reportDetailsHelp, style: quiet),
              const SizedBox(height: 12),
              SelectableText(l10n.reportHelp(supportAddress), style: quiet),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AboveKeyboard(
        child: ActionBar([
          ActionBarItem(
            key: const Key('report.copy'),
            label: l10n.reportCopy,
            onPressed: ready ? _copy : null,
          ),
          ActionBarItem(
            key: const Key('report.send'),
            label: l10n.reportSend,
            primary: true,
            onPressed: ready ? _send : null,
          ),
        ]),
      ),
    );
  }
}
