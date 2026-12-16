package io.github.rupadey404.ai_reply_assistant.notify

import java.security.MessageDigest

/** Turns a [RawNotification] into a [ParsedNotification], or null to ignore it. */
object NotificationParser {

    private val appByPackage = mapOf(
        "com.whatsapp" to "whatsapp",
        "com.whatsapp.w4b" to "whatsapp",
        "com.facebook.orca" to "messenger",
    )

    fun parse(input: RawNotification): ParsedNotification? {
        val app = appByPackage[input.packageName] ?: return null
        // Group summaries ("5 messages from 2 chats") repeat messages we
        // already got from the per-chat notifications.
        if (input.isGroupSummary) return null

        val last = input.messages.lastOrNull()
        val sender = (last?.first ?: input.title)?.trim().orEmpty()
        val text = (last?.second ?: input.text)?.trim().orEmpty()
        if (text.isEmpty() || sender.isEmpty()) return null

        val isGroup = input.isGroupConversation
        val conversationTitle = if (isGroup) input.conversationTitle else null

        return ParsedNotification(
            key = input.key,
            app = app,
            sender = sender,
            text = text,
            isGroup = isGroup,
            conversationTitle = conversationTitle,
            postedAtMillis = input.postTime,
            hasReplyAction = input.hasRemoteInputAction,
            dedupeId = sha1(
                "${input.packageName}|${conversationTitle ?: sender}|$sender|$text|${input.postTime}",
            ),
        )
    }

    private fun sha1(s: String): String =
        MessageDigest.getInstance("SHA-1")
            .digest(s.toByteArray(Charsets.UTF_8))
            .joinToString("") { "%02x".format(it) }
}
