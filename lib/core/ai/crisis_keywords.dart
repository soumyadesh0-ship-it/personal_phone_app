/// Single source of truth for on-device crisis pre-check keywords.
///
/// Checked locally BEFORE any AI call leaves the phone (`docs/spec.md` §8.4
/// and §23). Keep all crisis terms centralized in this one file.
const List<String> kCrisisKeywords = [
  'kill myself',
  'end my life',
  'want to die',
  'suicidal',
  'suicide',
  'self-harm',
  'self harm',
  'hurt myself',
  'cut myself',
  'no reason to live',
  'better off dead',
];

/// Free, 24×7 mental health helpline referenced in `docs/spec.md` §8.4.
const String kCrisisHelplineName = 'Tele-MANAS';
const String kCrisisHelplineNumber = '14416';
const String kCrisisSupportMessage =
    'It sounds like you might be going through a difficult time. '
    'This entry was not sent to AI.\n\n'
    'Please consider reaching out to Tele-MANAS ($kCrisisHelplineNumber, free, 24×7, India) '
    'or someone you trust.';
