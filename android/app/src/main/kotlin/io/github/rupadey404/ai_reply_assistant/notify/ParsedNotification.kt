package io.github.rupadey404.ai_reply_assistant.notify

/**
 * The plain data we read out of an Android notification. Keeping it free of
 * Android classes lets [NotificationParser] be tested with plain JUnit.
 * Building it from a real `StatusBarNotification` is done by the listener
 * service (Task 2).
 */
data class RawNotification(
    val packageName: String,
    val key: String,
    val postTime: Long,
    val isGroupSummary: Boolean,
    val title: String?,
    val text: String?,
    val conversationTitle: String?,
    /** (sender, text) pairs from MessagingStyle, oldest first. */
    val messages: List<Pair<String, String>>,
    val isGroupConversation: Boolean,
    val hasRemoteInputAction: Boolean,
)

/** One incoming chat message, ready to hand to Dart. */
data class ParsedNotification(
    val key: String,
    /** "whatsapp" or "messenger". */
    val app: String,
    val sender: String,
    val text: String,
    val isGroup: Boolean,
    val conversationTitle: String?,
    val postedAtMillis: Long,
    val hasReplyAction: Boolean,
    val dedupeId: String,
)
