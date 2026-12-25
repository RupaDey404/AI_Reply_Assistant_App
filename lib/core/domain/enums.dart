/// Where a message came from.
enum MessageApp { whatsapp, messenger }

/// A real notification, or a fake one typed in Test Mode.
enum MessageSource { real, fake }

/// How serious a message is. Keep this order: later = more serious,
/// and [worst] compares by index.
enum TriageLevel { normal, risky, urgent }

/// Who writes the suggestions: the real Claude API or the built-in mock.
enum AiMode { mock, claude }
