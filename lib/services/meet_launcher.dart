import 'package:url_launcher/url_launcher.dart';

/// Utilities for validating and opening Google Meet links externally.
class MeetLauncher {
  MeetLauncher._();

  /// Normalizes a Google Meet URL or short room code into a valid `https://` URI.
  ///
  /// Accepts full `https://meet.google.com/abc-defg-hij` links as well as bare
  /// `meet.google.com/...` or room codes like `abc-defg-hij`.
  static Uri? parseMeetUri(String? rawInput) {
    if (rawInput == null) return null;
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final uri = Uri.tryParse(trimmed);
      if (uri == null || uri.host.isEmpty) return null;
      return uri;
    }

    if (trimmed.startsWith('meet.google.com/')) {
      return Uri.tryParse('https://$trimmed');
    }

    final codePattern = RegExp(r'^[a-zA-Z]{3}-[a-zA-Z]{4}-[a-zA-Z]{3}$');
    if (codePattern.hasMatch(trimmed)) {
      return Uri.tryParse('https://meet.google.com/$trimmed');
    }

    return null;
  }

  /// Launches the given Google Meet URL in the OS browser or Meet app.
  static Future<bool> openMeetLink(String? rawLink) async {
    final uri = parseMeetUri(rawLink);
    if (uri == null) return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
