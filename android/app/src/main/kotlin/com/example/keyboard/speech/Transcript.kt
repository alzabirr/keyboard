package com.example.keyboard.speech

import org.json.JSONArray
import org.json.JSONObject

/** Turns the engine's events into the sentence so far. */
class Transcript {
    private val final = mutableListOf<String>()
    private var provisional = emptyList<String>()

    fun apply(events: ByteArray?) {
        if (events == null || events.isEmpty()) return
        val list = JSONArray(String(events, Charsets.UTF_8))
        for (i in 0 until list.length()) {
            val event = list.getJSONObject(i)
            when (event.optString("type")) {
                "commit" -> {
                    final += event.words("words")
                    provisional = emptyList()
                }
                "replace" -> {
                    final.clear()
                    final += event.words("words")
                    provisional = emptyList()
                }
                "partial" -> provisional = event.words("open") + event.words("tail")
            }
        }
    }

    /**
     * Words the speaker said. The engine's "..." for an unfinished sentence is dropped,
     * and so is the full stop it sometimes adds after a Bengali one.
     */
    fun text(): String {
        return (final + provisional).joinToString(" ").replace(doubleStop, "।").trim().removeSuffix("...").trimEnd()
    }

    private val doubleStop = Regex("।\\s*\\.+")

    private fun JSONObject.words(key: String): List<String> {
        val array = optJSONArray(key) ?: return emptyList()
        return (0 until array.length()).map { array.getJSONObject(it).getString("text") }.filter { it.isNotBlank() }
    }
}
