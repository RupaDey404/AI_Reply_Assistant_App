import 'package:ai_reply_assistant/core/domain/enums.dart';
import 'package:ai_reply_assistant/features/triage/domain/keyword_triage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('urgent', () {
    for (final text in [
      'ami hospital e',
      'হাসপাতালে আছি',
      'accident hoise',
      'এখনই ফোন দাও',
      'call me now',
      'EMERGENCY',
      'jaldi phone de',
    ]) {
      test('"$text" is urgent', () {
        expect(keywordTriage(text).level, TriageLevel.urgent);
      });
    }
  });

  group('risky', () {
    for (final text in [
      '500 taka pathabi?',
      'টাকা লাগবে',
      'bkash e pathao',
      'OTP ta bolo',
      'password ki?',
      'promise kor',
      'কথা দাও',
    ]) {
      test('"$text" is risky', () {
        expect(keywordTriage(text).level, TriageLevel.risky);
      });
    }
  });

  group('normal', () {
    for (final text in ['kal khela dekhte jabi?', '😂😂', '', 'shopping e jabo']) {
      test('"$text" is normal', () {
        final r = keywordTriage(text);
        expect(r.level, TriageLevel.normal);
        expect(r.matched, isEmpty);
      });
    }
  });

  test('urgent wins over risky and both words are listed', () {
    final r = keywordTriage('hospital e, taka lagbe');
    expect(r.level, TriageLevel.urgent);
    expect(r.matched, containsAll(['hospital', 'taka']));
  });

  test('worst picks the more serious level', () {
    expect(worst(TriageLevel.normal, TriageLevel.risky), TriageLevel.risky);
    expect(worst(TriageLevel.urgent, TriageLevel.risky), TriageLevel.urgent);
    expect(worst(TriageLevel.normal, TriageLevel.normal), TriageLevel.normal);
  });
}
