// SPIKE ONLY (Task 2). Deleted in Task 13, when the real database arrives.
//
// The background engine writes the last messages here; the spike screen in
// the UI engine reads them every 2 seconds. SharedPreferencesAsync is used
// because it has no in-memory cache, so both engines see the same data.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../platform/native_bridge.dart';

class SpikeEntry {
  SpikeEntry(this.message, {this.gone = false});

  final IncomingNotification message;

  /// True once the notification was removed (Reply no longer possible).
  bool gone;

  Map<String, Object?> toJson() => {...message.toMap(), 'gone': gone};

  static SpikeEntry fromJson(Map<String, Object?> m) =>
      SpikeEntry(IncomingNotification.fromMap(m), gone: m['gone'] == true);
}

class SpikeStore {
  static const _key = 'spike_messages';
  static const _max = 20;

  final _prefs = SharedPreferencesAsync();

  Future<List<SpikeEntry>> load() async {
    final raw = await _prefs.getStringList(_key) ?? const [];
    return raw
        .map((s) => SpikeEntry.fromJson(jsonDecode(s) as Map<String, Object?>))
        .toList();
  }

  Future<void> _save(List<SpikeEntry> entries) => _prefs.setStringList(
    _key,
    entries.map((e) => jsonEncode(e.toJson())).toList(),
  );

  /// Newest first; the same message (dedupeId) is stored once.
  Future<void> add(IncomingNotification m) async {
    final entries = await load();
    if (entries.any((e) => e.message.dedupeId == m.dedupeId)) return;
    entries.insert(0, SpikeEntry(m));
    if (entries.length > _max) entries.removeRange(_max, entries.length);
    await _save(entries);
  }

  Future<void> markGone(String key) async {
    final entries = await load();
    var changed = false;
    for (final e in entries) {
      if (e.message.key == key && !e.gone) {
        e.gone = true;
        changed = true;
      }
    }
    if (changed) await _save(entries);
  }

  Future<void> clear() => _prefs.remove(_key);
}
