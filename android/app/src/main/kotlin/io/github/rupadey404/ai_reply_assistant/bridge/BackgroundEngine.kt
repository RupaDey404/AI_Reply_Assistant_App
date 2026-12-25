package io.github.rupadey404.ai_reply_assistant.bridge

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

/**
 * A Flutter engine with no screen that runs `backgroundMain()` from
 * `lib/background_main.dart`. It keeps working when the app's UI is closed,
 * so no message is missed.
 *
 * Messages that arrive before Dart says "ready" wait in [pending].
 */
object BackgroundEngine {
    private const val MAX_PENDING = 200

    private val main = Handler(Looper.getMainLooper())
    private var engine: FlutterEngine? = null
    private var channel: MethodChannel? = null
    private var ready = false
    private val pending = ArrayDeque<Pair<String, Any?>>()

    fun ensureStarted(context: Context) {
        val app = context.applicationContext
        main.post { startIfNeeded(app) }
    }

    /** Sends a call to Dart now, or later once Dart is ready. */
    fun send(method: String, arguments: Any?) {
        main.post {
            val ch = channel
            if (ready && ch != null) {
                ch.invokeMethod(method, arguments)
            } else {
                pending.addLast(method to arguments)
                while (pending.size > MAX_PENDING) pending.removeFirst()
            }
        }
    }

    private fun startIfNeeded(context: Context) {
        if (engine != null) return

        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(context)
        loader.ensureInitializationComplete(context, null)

        // Plugins (shared_preferences and others) register automatically.
        val e = FlutterEngine(context)
        val ch = MethodChannel(e.dartExecutor.binaryMessenger, BRIDGE_CHANNEL)
        ch.setMethodCallHandler(BridgeHandler(context) { markReady() })
        e.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(
                loader.findAppBundlePath(),
                "package:ai_reply_assistant/background_main.dart",
                "backgroundMain",
            ),
        )
        engine = e
        channel = ch
    }

    private fun markReady() {
        ready = true
        val ch = channel ?: return
        while (pending.isNotEmpty()) {
            val (method, arguments) = pending.removeFirst()
            ch.invokeMethod(method, arguments)
        }
    }
}
