import '../../../core/domain/enums.dart';

/// The result of checking a message against the keyword lists.
class TriageResult {
  const TriageResult(this.level, this.matched);

  final TriageLevel level;

  /// Every keyword found in the message, urgent and risky.
  final List<String> matched;
}

/// Words that mean "someone may need help right now".
/// Bangla, Banglish and English; matched as lowercase substrings.
const urgentKeywords = [
  'hospital',
  'হাসপাতাল',
  'accident',
  'এক্সিডেন্ট',
  'দুর্ঘটনা',
  'emergency',
  'ইমার্জেন্সি',
  'জরুরি',
  'urgent',
  'ambulance',
  'অ্যাম্বুলেন্স',
  'police',
  'পুলিশ',
  'call me now',
  'phone de',
  'phone dao',
  'jaldi phone',
  'ekhoni phone',
  'ফোন দাও',
  'ফোন দে',
  'এখনই ফোন',
  'বাঁচাও',
];

/// Words about money, promises or secrets: never auto-reply to these.
/// Kept specific on purpose: a bare "pin" would also match "shopping".
const riskyKeywords = [
  'taka',
  'টাকা',
  'bkash',
  'বিকাশ',
  'nagad',
  'নগদ',
  'loan',
  'dhar',
  'ধার',
  'otp',
  'password',
  'পাসওয়ার্ড',
  'pin code',
  'pin number',
  'পিন',
  'account number',
  'card number',
  'promise',
  'kotha dao',
  'কথা দাও',
  'কথা দে',
];

/// Checks [text] against the keyword lists.
TriageResult keywordTriage(String text) {
  final lower = text.toLowerCase();
  final urgent = urgentKeywords.where(lower.contains).toList();
  final risky = riskyKeywords.where(lower.contains).toList();

  final level = urgent.isNotEmpty
      ? TriageLevel.urgent
      : risky.isNotEmpty
      ? TriageLevel.risky
      : TriageLevel.normal;
  return TriageResult(level, [...urgent, ...risky]);
}

/// The more serious of two levels (urgent > risky > normal).
TriageLevel worst(TriageLevel a, TriageLevel b) => a.index >= b.index ? a : b;
