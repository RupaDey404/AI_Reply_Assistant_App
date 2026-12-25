import 'package:ai_reply_assistant/core/domain/enums.dart';
import 'package:ai_reply_assistant/core/domain/incoming_message.dart';
import 'package:ai_reply_assistant/platform/native_bridge.dart';
import 'package:flutter_test/flutter_test.dart';

IncomingNotification notification({
  String app = 'whatsapp',
  String sender = 'Rahim',
  bool isGroup = false,
  String? conversationTitle,
}) => IncomingNotification(
  key: 'k1',
  app: app,
  sender: sender,
  text: 'kal ashbi?',
  isGroup: isGroup,
  conversationTitle: conversationTitle,
  postedAt: DateTime(2026, 12, 20, 10, 30),
  hasReplyAction: true,
  dedupeId: 'd1',
);

void main() {
  test('fromNotification copies the fields and marks the message real', () {
    final m = IncomingMessage.fromNotification(notification());

    expect(m.id, 'd1');
    expect(m.notificationKey, 'k1');
    expect(m.app, MessageApp.whatsapp);
    expect(m.sender, 'Rahim');
    expect(m.text, 'kal ashbi?');
    expect(m.isGroup, isFalse);
    expect(m.conversationTitle, isNull);
    expect(m.receivedAt, DateTime(2026, 12, 20, 10, 30));
    expect(m.source, MessageSource.real);
  });

  test('messenger app name maps to MessageApp.messenger', () {
    final m = IncomingMessage.fromNotification(notification(app: 'messenger'));
    expect(m.app, MessageApp.messenger);
  });

  test('contactKey is app plus sender for a single chat', () {
    final m = IncomingMessage.fromNotification(notification());
    expect(m.contactKey, 'whatsapp:Rahim');
  });

  test('contactKey is app plus group name for a group', () {
    final m = IncomingMessage.fromNotification(
      notification(sender: 'Ma', isGroup: true, conversationTitle: 'Family'),
    );
    expect(m.contactKey, 'whatsapp:Family');
  });
}
