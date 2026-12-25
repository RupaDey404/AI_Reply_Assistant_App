package io.github.rupadey404.ai_reply_assistant

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.github.rupadey404.ai_reply_assistant.bridge.BRIDGE_CHANNEL
import io.github.rupadey404.ai_reply_assistant.bridge.BridgeHandler

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The UI can ask for permissions and send replies.
        // New messages go to the background engine, not here.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BRIDGE_CHANNEL)
            .setMethodCallHandler(BridgeHandler(applicationContext))
    }
}
