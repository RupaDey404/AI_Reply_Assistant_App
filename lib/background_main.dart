import 'dart:ui';

import 'package:flutter/widgets.dart';

import 'platform/native_bridge.dart';
import 'spike/spike_store.dart';

/// Runs in the background Flutter engine that the Kotlin listener service
/// starts (BackgroundEngine.kt). It keeps running when the app is closed.
///
/// For the Task 2 spike it only stores incoming messages; Task 12 replaces
/// this with the real message pipeline.
@pragma('vm:entry-point')
Future<void> backgroundMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();

  final bridge = NativeBridge();
  final store = SpikeStore();

  bridge.messages.listen(store.add);
  bridge.removedKeys.listen(store.markGone);

  // Tell Kotlin we are listening, so it sends any messages it queued.
  await bridge.ready();
}
