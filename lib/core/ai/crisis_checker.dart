import 'crisis_keywords.dart';

/// On-device first-layer crisis safeguard run before every AI request.
class CrisisChecker {
  CrisisChecker._();

  /// Returns `true` if [text] contains any configured crisis phrase.
  static bool containsCrisisSignal(String text) {
    final normalized = text.toLowerCase();
    for (final keyword in kCrisisKeywords) {
      if (normalized.contains(keyword)) {
        return true;
      }
    }
    return false;
  }
}
