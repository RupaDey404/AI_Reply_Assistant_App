import '../../platform/native_bridge.dart';
import 'enums.dart';

/// One incoming chat message, as the rest of the app sees it.
class IncomingMessage {
  const IncomingMessage({
    required this.id,
    required this.notificationKey,
    required this.app,
    required this.sender,
    required this.text,
    required this.isGroup,
    required this.conversationTitle,
    required this.receivedAt,
    required this.source,
  });

  factory IncomingMessage.fromNotification(IncomingNotification n) {
    return IncomingMessage(
      id: n.dedupeId,
      notificationKey: n.key,
      app: MessageApp.values.byName(n.app),
      sender: n.sender,
      text: n.text,
      isGroup: n.isGroup,
      conversationTitle: n.conversationTitle,
      receivedAt: n.postedAt,
      source: MessageSource.real,
    );
  }

  /// The dedupe id: the same message seen twice has the same id.
  final String id;

  /// Android's notification key, used to send a reply.
  final String notificationKey;
  final MessageApp app;
  final String sender;
  final String text;
  final bool isGroup;

  /// The group name, for group chats.
  final String? conversationTitle;
  final DateTime receivedAt;
  final MessageSource source;

  /// One chat: the group for group messages, the sender otherwise.
  String get contactKey => '${app.name}:${conversationTitle ?? sender}';
}
