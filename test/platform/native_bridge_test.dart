import 'package:ai_reply_assistant/platform/native_bridge.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('ai_reply/bridge');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<MethodCall> calls;
  late NativeBridge bridge;

  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'sendReply':
        case 'isReplyAvailable':
        case 'isNotificationAccessGranted':
        case 'isDndAccessGranted':
          return true;
        default:
          return null;
      }
    });
    bridge = NativeBridge();
  });

  tearDown(() {
    bridge.dispose();
    messenger.setMockMethodCallHandler(channel, null);
  });

  /// Pretends the Kotlin side called [method] on the Dart side.
  Future<void> fromNative(String method, Object? arguments) async {
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall(method, arguments)),
      (_) {},
    );
  }

  test('sendReply calls native with key and text', () async {
    final ok = await bridge.sendReply('0|com.whatsapp|1|abc', 'test ok');

    expect(ok, isTrue);
    expect(calls.single.method, 'sendReply');
    expect(calls.single.arguments, {
      'key': '0|com.whatsapp|1|abc',
      'text': 'test ok',
    });
  });

  test('isReplyAvailable passes the key', () async {
    expect(await bridge.isReplyAvailable('k1'), isTrue);
    expect(calls.single.method, 'isReplyAvailable');
    expect(calls.single.arguments, {'key': 'k1'});
  });

  test('permission helpers call the matching native methods', () async {
    expect(await bridge.isNotificationAccessGranted(), isTrue);
    await bridge.openNotificationAccessSettings();
    expect(await bridge.isDndAccessGranted(), isTrue);
    await bridge.openDndAccessSettings();
    await bridge.ready();

    expect(calls.map((c) => c.method), [
      'isNotificationAccessGranted',
      'openNotificationAccessSettings',
      'isDndAccessGranted',
      'openDndAccessSettings',
      'ready',
    ]);
  });

  test('onMessage map becomes IncomingNotification', () async {
    final received = bridge.messages.first;

    await fromNative('onMessage', {
      'key': '0|com.whatsapp|1|abc',
      'app': 'whatsapp',
      'sender': 'Ma',
      'text': 'bari ashbi?',
      'isGroup': true,
      'conversationTitle': 'Family',
      'postedAtMillis': 1700000000000,
      'hasReplyAction': true,
      'dedupeId': 'd1',
    });

    final n = await received;
    expect(n.key, '0|com.whatsapp|1|abc');
    expect(n.app, 'whatsapp');
    expect(n.sender, 'Ma');
    expect(n.text, 'bari ashbi?');
    expect(n.isGroup, isTrue);
    expect(n.conversationTitle, 'Family');
    expect(n.postedAt, DateTime.fromMillisecondsSinceEpoch(1700000000000));
    expect(n.hasReplyAction, isTrue);
    expect(n.dedupeId, 'd1');
  });

  test('onMessage with no conversationTitle gives null', () async {
    final received = bridge.messages.first;

    await fromNative('onMessage', {
      'key': 'k',
      'app': 'messenger',
      'sender': 'Rahim',
      'text': 'hi',
      'isGroup': false,
      'conversationTitle': null,
      'postedAtMillis': 1,
      'hasReplyAction': false,
      'dedupeId': 'd2',
    });

    final n = await received;
    expect(n.conversationTitle, isNull);
    expect(n.hasReplyAction, isFalse);
  });

  test('onNotificationRemoved emits key', () async {
    final removed = bridge.removedKeys.first;

    await fromNative('onNotificationRemoved', {'key': 'k9'});

    expect(await removed, 'k9');
  });

  test('IncomingNotification round-trips through toMap', () {
    final n = IncomingNotification.fromMap({
      'key': 'k',
      'app': 'whatsapp',
      'sender': 'S',
      'text': 'T',
      'isGroup': false,
      'conversationTitle': null,
      'postedAtMillis': 5,
      'hasReplyAction': true,
      'dedupeId': 'd',
    });
    expect(IncomingNotification.fromMap(n.toMap()).toMap(), n.toMap());
  });
}
