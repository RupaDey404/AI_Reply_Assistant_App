// SPIKE ONLY (Task 2). A bare test screen for the phone check:
// notification access, incoming messages, and a "Reply: test ok" button.
// Deleted in Task 13.

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../platform/native_bridge.dart';
import 'spike_store.dart';

class SpikeScreen extends StatefulWidget {
  const SpikeScreen({super.key});

  @override
  State<SpikeScreen> createState() => _SpikeScreenState();
}

class _SpikeScreenState extends State<SpikeScreen> with WidgetsBindingObserver {
  final _bridge = NativeBridge();
  final _store = SpikeStore();
  Timer? _timer;
  bool? _access;
  List<SpikeEntry> _entries = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back from the Settings screen: check access again.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final access = await _bridge.isNotificationAccessGranted();
    final entries = await _store.load();
    if (!mounted) return;
    setState(() {
      _access = access;
      _entries = entries;
    });
  }

  Future<void> _reply(SpikeEntry e) async {
    final ok = await _bridge.sendReply(e.message.key, 'test ok');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Reply sent to ${e.message.sender}'
              : 'Could not send: the notification is gone',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _bridge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Spike: notification test'),
        actions: [
          IconButton(
            tooltip: 'Clear list',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              await _store.clear();
              await _refresh();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          ListTile(
            leading: Icon(
              _access == true ? Icons.check_circle : Icons.error_outline,
              color: _access == true ? Colors.green : Colors.red,
            ),
            title: Text(
              _access == null
                  ? 'Checking notification access...'
                  : _access!
                  ? 'Notification access: ON'
                  : 'Notification access: OFF',
            ),
            trailing: _access == true
                ? null
                : FilledButton(
                    onPressed: _bridge.openNotificationAccessSettings,
                    child: const Text('Turn on'),
                  ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _entries.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No messages yet.\n'
                        'Ask someone to send you a WhatsApp or Messenger message.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: _entries.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) => _tile(_entries[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _tile(SpikeEntry e) {
    final m = e.message;
    final where = m.isGroup ? '${m.app} · group "${m.conversationTitle}"' : m.app;
    final time = TimeOfDay.fromDateTime(m.postedAt).format(context);
    final canReply = m.hasReplyAction && !e.gone;
    return ListTile(
      title: Text('${m.sender}: ${m.text}'),
      subtitle: Text(
        '$where · $time'
        '${m.hasReplyAction ? '' : ' · no Reply button'}'
        '${e.gone ? ' · notification gone' : ''}',
      ),
      trailing: FilledButton.tonal(
        onPressed: canReply ? () => _reply(e) : null,
        child: const Text('Reply: test ok'),
      ),
    );
  }
}
