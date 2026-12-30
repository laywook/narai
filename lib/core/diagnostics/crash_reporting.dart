import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Only lets the app send reports, so it is safe to publish. Build with an
/// empty `--dart-define=SENTRY_DSN=` to turn reporting off.
const _dsn = String.fromEnvironment(
  'SENTRY_DSN',
  defaultValue:
      'https://6b25898558ac41b3daa01eec59338387'
      '@o4512691194036224.ingest.de.sentry.io/4512691208716368',
);

/// Starts Sentry with no user identity, request payloads or screen capture.
Future<void> startCrashReporting() async {
  if (_dsn.isEmpty || !kReleaseMode) return;
  try {
    await SentryFlutter.init((options) {
      options.dsn = _dsn;
      options.sendDefaultPii = false;
      options.enableAutoSessionTracking = false;
      options.attachScreenshot = false;
      options.attachViewHierarchy = false;
      // Native crash reports skip beforeSend and would keep their messages and
      // an installation ID. AndroidManifest.xml turns off the NDK's part.
      options.enableNativeCrashHandling = false;
      options.beforeSend = scrubCrashEvent;
    });
  } catch (_) {
    // Crash reporting is best effort and must never block startup.
  }
}

/// Reports an error the app caught and showed, which Sentry cannot see by
/// itself. Does nothing while reporting is off.
Future<void> reportHandledError(Object error, StackTrace? stackTrace) =>
    Sentry.captureException(error, stackTrace: stackTrace);

/// Drops the fields that could carry words, keys or identity.
SentryEvent? scrubCrashEvent(SentryEvent event, Hint hint) {
  event
    ..user = null
    ..request = null
    ..breadcrumbs = null
    // ignore: deprecated_member_use
    ..extra = null;
  // Flutter's error details can quote the widget text on screen.
  event.contexts.remove('flutter_error_details');
  if (event.contexts.device case final device?) {
    // A permanent installation ID, and a name the owner may have chosen.
    event.contexts.device = SentryDevice.fromJson(
      device.toJson()
        ..remove('id')
        ..remove('name'),
    );
  }
  for (final exception in event.exceptions ?? const <SentryException>[]) {
    // SQLite and format errors quote the values they failed on.
    exception.value = null;
  }
  return event;
}
