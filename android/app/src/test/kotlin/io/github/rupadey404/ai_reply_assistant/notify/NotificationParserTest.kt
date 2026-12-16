package io.github.rupadey404.ai_reply_assistant.notify

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class NotificationParserTest {

    private fun raw(
        packageName: String = "com.whatsapp",
        key: String = "0|com.whatsapp|1|abc|10123",
        postTime: Long = 1_700_000_000_000L,
        isGroupSummary: Boolean = false,
        title: String? = "Rahim",
        text: String? = "kal ashbi?",
        conversationTitle: String? = null,
        messages: List<Pair<String, String>> = emptyList(),
        isGroupConversation: Boolean = false,
        hasRemoteInputAction: Boolean = true,
    ) = RawNotification(
        packageName = packageName,
        key = key,
        postTime = postTime,
        isGroupSummary = isGroupSummary,
        title = title,
        text = text,
        conversationTitle = conversationTitle,
        messages = messages,
        isGroupConversation = isGroupConversation,
        hasRemoteInputAction = hasRemoteInputAction,
    )

    @Test
    fun ignores_unknown_package() {
        assertNull(NotificationParser.parse(raw(packageName = "com.example.other")))
    }

    @Test
    fun ignores_group_summary() {
        assertNull(NotificationParser.parse(raw(isGroupSummary = true)))
    }

    @Test
    fun parses_whatsapp_single_chat() {
        val p = NotificationParser.parse(raw())
        assertNotNull(p)
        p!!
        assertEquals("Rahim", p.sender)
        assertEquals("kal ashbi?", p.text)
        assertEquals("whatsapp", p.app)
        assertFalse(p.isGroup)
        assertNull(p.conversationTitle)
        assertTrue(p.hasReplyAction)
        assertEquals("0|com.whatsapp|1|abc|10123", p.key)
        assertEquals(1_700_000_000_000L, p.postedAtMillis)
    }

    @Test
    fun parses_whatsapp_business_as_whatsapp() {
        assertEquals("whatsapp", NotificationParser.parse(raw(packageName = "com.whatsapp.w4b"))!!.app)
    }

    @Test
    fun parses_last_message_from_messaging_style() {
        val p = NotificationParser.parse(
            raw(text = "2 new messages", messages = listOf("Rahim" to "hi", "Rahim" to "kal ashbi?")),
        )!!
        assertEquals("kal ashbi?", p.text)
        assertEquals("Rahim", p.sender)
    }

    @Test
    fun parses_group_sender_and_title() {
        val p = NotificationParser.parse(
            raw(
                title = "Family",
                conversationTitle = "Family",
                isGroupConversation = true,
                messages = listOf("Ma" to "bari ashbi?"),
            ),
        )!!
        assertEquals("Ma", p.sender)
        assertEquals("bari ashbi?", p.text)
        assertTrue(p.isGroup)
        assertEquals("Family", p.conversationTitle)
    }

    @Test
    fun parses_messenger() {
        assertEquals("messenger", NotificationParser.parse(raw(packageName = "com.facebook.orca"))!!.app)
    }

    @Test
    fun same_message_same_dedupe_id() {
        val a = NotificationParser.parse(raw())!!
        val b = NotificationParser.parse(raw())!!
        assertEquals(a.dedupeId, b.dedupeId)
        val c = NotificationParser.parse(raw(text = "onno kotha"))!!
        assertTrue(a.dedupeId != c.dedupeId)
    }

    @Test
    fun ignores_empty_text() {
        assertNull(NotificationParser.parse(raw(text = "", messages = emptyList())))
        assertNull(NotificationParser.parse(raw(text = null, messages = emptyList())))
    }

    @Test
    fun no_reply_action_is_reported() {
        assertFalse(NotificationParser.parse(raw(hasRemoteInputAction = false))!!.hasReplyAction)
    }
}
