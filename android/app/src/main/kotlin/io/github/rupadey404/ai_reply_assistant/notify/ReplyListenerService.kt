package io.github.rupadey404.ai_reply_assistant.notify

import android.app.Notification
import android.app.Person
import android.os.Build
import android.os.Bundle
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import io.github.rupadey404.ai_reply_assistant.bridge.BackgroundEngine
import io.github.rupadey404.ai_reply_assistant.bridge.TAG
import io.github.rupadey404.ai_reply_assistant.bridge.toMap

/**
 * Android calls this service for every notification on the phone, once the
 * user has given the app Notification Access. We keep only WhatsApp and
 * Messenger chat messages (see [NotificationParser]) and hand them to Dart.
 */
class ReplyListenerService : NotificationListenerService() {

    override fun onListenerConnected() {
        BackgroundEngine.ensureStarted(this)
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val parsed = NotificationParser.parse(sbn.toRaw()) ?: return
        val actions = sbn.notification.actions.orEmpty().joinToString {
            "'${it.title}'(inputs=${it.remoteInputs?.size ?: 0})"
        }
        Log.d(TAG, "posted ${sbn.packageName} key=${sbn.key} actions=[$actions]")
        ReplyActionRegistry.put(sbn.key, replyActionOf(sbn.notification))
        BackgroundEngine.ensureStarted(this)
        BackgroundEngine.send("onMessage", parsed.toMap())
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification) {
        if (ReplyActionRegistry.remove(sbn.key)) {
            Log.d(TAG, "removed key=${sbn.key}")
            BackgroundEngine.send("onNotificationRemoved", mapOf("key" to sbn.key))
        }
    }
}

/** The notification action that takes typed text (the "Reply" button), if any. */
fun replyActionOf(n: Notification): Notification.Action? =
    n.actions?.firstOrNull { it.remoteInputs?.isNotEmpty() == true }

/** Reads the plain data out of an Android notification. */
fun StatusBarNotification.toRaw(): RawNotification {
    val n = notification
    val extras = n.extras
    return RawNotification(
        packageName = packageName,
        key = key,
        postTime = postTime,
        isGroupSummary = (n.flags and Notification.FLAG_GROUP_SUMMARY) != 0,
        title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString(),
        text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString(),
        conversationTitle =
            extras.getCharSequence(Notification.EXTRA_CONVERSATION_TITLE)?.toString(),
        messages = messagingStyleMessages(extras),
        isGroupConversation =
            extras.getBoolean(Notification.EXTRA_IS_GROUP_CONVERSATION, false),
        hasRemoteInputAction = replyActionOf(n) != null,
    )
}

/** (sender, text) pairs from a MessagingStyle notification, oldest first. */
private fun messagingStyleMessages(extras: Bundle): List<Pair<String, String>> {
    @Suppress("DEPRECATION")
    val items = extras.getParcelableArray(Notification.EXTRA_MESSAGES) ?: return emptyList()
    return items.mapNotNull { item ->
        val b = item as? Bundle ?: return@mapNotNull null
        val text = b.getCharSequence("text")?.toString() ?: return@mapNotNull null
        val sender = b.getCharSequence("sender")?.toString()
            ?: senderPersonName(b)
            ?: return@mapNotNull null
        sender to text
    }
}

private fun senderPersonName(b: Bundle): String? {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return null
    @Suppress("DEPRECATION")
    val person = b.getParcelable<Person>("sender_person")
    return person?.name?.toString()
}
