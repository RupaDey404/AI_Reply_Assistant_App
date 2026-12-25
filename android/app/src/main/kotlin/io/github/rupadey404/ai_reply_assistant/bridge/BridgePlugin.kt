package io.github.rupadey404.ai_reply_assistant.bridge

import android.app.NotificationManager
import android.app.PendingIntent
import android.app.RemoteInput
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.provider.Settings
import android.util.Log
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.github.rupadey404.ai_reply_assistant.notify.ParsedNotification
import io.github.rupadey404.ai_reply_assistant.notify.ReplyActionRegistry
import io.github.rupadey404.ai_reply_assistant.notify.ReplyListenerService

/** Name of the channel shared with `lib/platform/native_bridge.dart`. */
const val BRIDGE_CHANNEL = "ai_reply/bridge"

/** Logcat tag: `adb logcat -s AiReply` shows only our lines. */
const val TAG = "AiReply"

/**
 * Answers the calls Dart makes on [BRIDGE_CHANNEL]. Used by both the UI
 * engine and the background engine; only the background engine passes
 * [onReady].
 */
class BridgeHandler(
    private val context: Context,
    private val onReady: (() -> Unit)? = null,
) : MethodChannel.MethodCallHandler {

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "ready" -> {
                onReady?.invoke()
                result.success(null)
            }
            "sendReply" -> result.success(
                sendReply(call.argument<String>("key")!!, call.argument<String>("text")!!),
            )
            "isReplyAvailable" -> result.success(
                ReplyActionRegistry.get(call.argument<String>("key")!!) != null,
            )
            "isNotificationAccessGranted" -> result.success(isNotificationAccessGranted())
            "openNotificationAccessSettings" -> {
                openSettings(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                result.success(null)
            }
            "isDndAccessGranted" -> result.success(
                context.getSystemService(NotificationManager::class.java)
                    .isNotificationPolicyAccessGranted,
            )
            "openDndAccessSettings" -> {
                openSettings(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                result.success(null)
            }
            "rebindListener" -> {
                android.service.notification.NotificationListenerService.requestRebind(
                    listenerComponent(),
                )
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /** Puts [text] into the notification's Reply box and "presses" send. */
    private fun sendReply(key: String, text: String): Boolean {
        val action = ReplyActionRegistry.get(key)
        if (action == null) {
            Log.w(TAG, "sendReply: no Reply action stored for key=$key")
            return false
        }
        val inputs = action.remoteInputs
        if (inputs.isNullOrEmpty()) {
            Log.w(TAG, "sendReply: action '${action.title}' has no RemoteInput")
            return false
        }
        Log.d(
            TAG,
            "sendReply: action='${action.title}' inputs=${inputs.map { it.resultKey }} " +
                "intent=${action.actionIntent}",
        )
        val results = Bundle().apply {
            inputs.forEach { putCharSequence(it.resultKey, text) }
        }
        val intent = Intent().addFlags(Intent.FLAG_RECEIVER_FOREGROUND)
        RemoteInput.addResultsToIntent(inputs, intent, results)
        return try {
            action.actionIntent.send(context, 0, intent)
            Log.d(TAG, "sendReply: PendingIntent sent")
            true
        } catch (e: PendingIntent.CanceledException) {
            Log.w(TAG, "sendReply: PendingIntent was cancelled", e)
            ReplyActionRegistry.remove(key)
            false
        }
    }

    private fun listenerComponent() = ComponentName(context, ReplyListenerService::class.java)

    private fun isNotificationAccessGranted(): Boolean {
        val enabled = Settings.Secure.getString(
            context.contentResolver,
            "enabled_notification_listeners",
        ) ?: return false
        return enabled.split(':').any {
            ComponentName.unflattenFromString(it) == listenerComponent()
        }
    }

    private fun openSettings(action: String) {
        context.startActivity(Intent(action).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }
}

/** The map shape `IncomingNotification.fromMap` in Dart expects. */
fun ParsedNotification.toMap(): Map<String, Any?> = mapOf(
    "key" to key,
    "app" to app,
    "sender" to sender,
    "text" to text,
    "isGroup" to isGroup,
    "conversationTitle" to conversationTitle,
    "postedAtMillis" to postedAtMillis,
    "hasReplyAction" to hasReplyAction,
    "dedupeId" to dedupeId,
)
