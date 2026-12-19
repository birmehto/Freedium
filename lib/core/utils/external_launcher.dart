import 'package:url_launcher/url_launcher.dart';

import 'app_log.dart';

/// Shared helper for launching non-WebView URLs safely outside the app.
abstract final class ExternalLauncher {
  /// Non-web schemes safe to hand off to the OS (email, dialer, SMS).
  static const Set<String> externalSchemes = {'mailto', 'tel', 'sms'};

  static bool isExternalScheme(String scheme) =>
      externalSchemes.contains(scheme.toLowerCase());

  /// Opens [rawUrl] using the platform's external handler.
  ///
  /// Returns `false` when the URL is invalid or no app can handle it.
  static Future<bool> open(String rawUrl, {String logName = 'App'}) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || rawUrl.isEmpty) return false;
    return openUri(uri, logName: logName);
  }

  /// Opens [uri] using the platform's external handler.
  static Future<bool> openUri(Uri uri, {String logName = 'App'}) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return true;
    } catch (error) {
      appLog(
        'Could not open $uri externally: $error',
        name: logName,
        level: LogLevel.warning,
      );
      return false;
    }
  }
}
