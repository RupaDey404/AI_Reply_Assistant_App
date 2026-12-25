import 'dart:async';

import 'package:flutter/services.dart';

/// One chat message read from a WhatsApp or Messenger notification
/// by the Kotlin listener service.
class IncomingNotification {
  const IncomingNotification({
    required this.key,
    required this.app,
    required this.sender,
    required this.text,
    required this.isGroup,
    required this.conversationTitle,
    required this.postedAt,
    required this.hasReplyAction,
    required this.dedupeId,
  });

  /// Android's notification key, used to send a reply to it.
  final String key;

  /// "whatsapp" or "messenger".
  final String app;
  final String sender;
  final String text;
  final bool isGroup;
  final String? conversationTitle;
  final DateTime postedAt;
  final bool hasReplyAction;

  /// Same message seen twice gives the same id.
  final String dedupeId;

  factory IncomingNotification.fromMap(Map<Object?, Object?> m) {
    return IncomingNotification(
      key: m['key']! as String,
      app: m['app']! as String,
      sender: m['sender']! as String,
      text: m['text']! as String,
      isGroup: m['isGroup']! as bool,
      conversationTitle: m['conversationTitle'] as String?,
      postedAt: DateTime.fromMillisecondsSinceEpoch(
        (m['postedAtMillis']! as num).toInt(),
      ),
      hasReplyAction: m['hasReplyAction']! as bool,
      dedupeId: m['dedupeId']! as String,
    );
  }

  Map<String, Object?> toMap() => {
    'key': key,
    'app': app,
    'sender': sender,
    'text': text,
    'isGroup': isGroup,
    'conversationTitle': conversationTitle,
    'postedAtMillis': postedAt.millisecondsSinceEpoch,
    'hasReplyAction': hasReplyAction,
    'dedupeId': dedupeId,
  };
}

/// Talks to the Kotlin side over the `ai_reply/bridge` channel.
///
/// Kotlin → Dart: `onMessage`, `onNotificationRemoved`.
/// Dart → Kotlin: everything else below.
class NativeBridge {
  NativeBridge({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName) {
    _channel.setMethodCallHandler(_onCall);
  }

  static const channelName = 'ai_reply/bridge';

  final MethodChannel _channel;
  final _messages = StreamController<IncomingNotification>.broadcast();
  final _removed = StreamController<String>.broadcast();

  /// New chat messages from the listener service.
  Stream<IncomingNotification> get messages => _messages.stream;

  /// Keys of notifications that went away (read, dismissed, replied).
  Stream<String> get removedKeys => _removed.stream;

  Future<Object?> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'onMessage':
        _messages.add(
          IncomingNotification.fromMap(call.arguments as Map<Object?, Object?>),
        );
      case 'onNotificationRemoved':
        _removed.add((call.arguments as Map<Object?, Object?>)['key']! as String);
    }
    return null;
  }

  /// Tells Kotlin this side is listening, so it can send queued messages.
  Future<void> ready() => _channel.invokeMethod<void>('ready');

  /// Sends [text] through the notification's Reply action.
  /// Returns false if the notification or its Reply action is gone.
  Future<bool> sendReply(String key, String text) async =>
      await _channel.invokeMethod<bool>('sendReply', {
        'key': key,
        'text': text,
      }) ??
      false;

  Future<bool> isReplyAvailable(String key) async =>
      await _channel.invokeMethod<bool>('isReplyAvailable', {'key': key}) ??
      false;

  Future<bool> isNotificationAccessGranted() async =>
      await _channel.invokeMethod<bool>('isNotificationAccessGranted') ?? false;

  Future<void> openNotificationAccessSettings() =>
      _channel.invokeMethod<void>('openNotificationAccessSettings');

  Future<bool> isDndAccessGranted() async =>
      await _channel.invokeMethod<bool>('isDndAccessGranted') ?? false;

  Future<void> openDndAccessSettings() =>
      _channel.invokeMethod<void>('openDndAccessSettings');

  void dispose() {
    _channel.setMethodCallHandler(null);
    _messages.close();
    _removed.close();
  }
}
