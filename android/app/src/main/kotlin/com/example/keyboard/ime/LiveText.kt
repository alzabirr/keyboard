package com.example.keyboard.ime

/**
 * Tells our own cursor movements from the user's while words are appearing.
 * Android reports positions late, so any length sent during this recording counts as ours.
 */
class LiveText {
    private var start = -1
    private val lengths = mutableSetOf<Int>()

    val shown get() = lengths.isNotEmpty()

    fun start(cursor: Int) {
        clear()
        start = cursor
    }

    fun sent(text: String) {
        lengths += text.length
    }

    fun clear() {
        start = -1
        lengths.clear()
    }

    /** [composingEnd] is -1 when the field has no composing text or does not report it. */
    fun explains(cursorStart: Int, cursorEnd: Int, composingEnd: Int): Boolean = when {
        cursorStart != cursorEnd -> false
        composingEnd >= 0 -> cursorEnd == composingEnd
        start < 0 -> true // the field never told us where the cursor was
        else -> cursorEnd - start in lengths
    }
}
