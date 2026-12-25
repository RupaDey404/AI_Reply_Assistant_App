package io.github.rupadey404.ai_reply_assistant.notify

import android.app.Notification

/**
 * Remembers the Reply action of each chat notification we passed to Dart,
 * by notification key, so a reply can be sent later.
 *
 * Kept in memory only: when the notification goes away (the user read the
 * chat, or the app replied), the Reply action stops working anyway.
 */
object ReplyActionRegistry {
    private const val MAX_ENTRIES = 200

    // LinkedHashMap keeps insertion order, so the oldest entry is dropped first.
    private val actions = LinkedHashMap<String, Notification.Action?>()

    @Synchronized
    fun put(key: String, action: Notification.Action?) {
        actions.remove(key)
        actions[key] = action
        while (actions.size > MAX_ENTRIES) {
            actions.remove(actions.keys.first())
        }
    }

    @Synchronized
    fun get(key: String): Notification.Action? = actions[key]

    /** Returns true if the key was known. */
    @Synchronized
    fun remove(key: String): Boolean {
        val known = actions.containsKey(key)
        actions.remove(key)
        return known
    }
}
