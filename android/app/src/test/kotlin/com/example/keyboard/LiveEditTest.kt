package com.example.keyboard

import com.example.keyboard.bubble.LiveEdit
import org.junit.Assert.assertEquals
import org.junit.Test

class LiveEditTest {
    @Test fun growingTextOnlyAdds() {
        assertEquals(LiveEdit(0, "Three"), LiveEdit.between("", "Three"))
        assertEquals(LiveEdit(0, " works"), LiveEdit.between("Three", "Three works"))
    }

    @Test fun aCorrectedWordIsReplacedWhole() {
        assertEquals(LiveEdit(6, "works for"), LiveEdit.between("Three weeks.", "Three works for"))
        assertEquals(LiveEdit(4, "তিনটায়"), LiveEdit.between("কাল তিনি", "কাল তিনটায়"))
    }

    @Test fun composingTextIsReplacedByTheInsertItself() {
        // "Hel" is still being composed by the user's keyboard: Android replaces it, so it must be sent again.
        assertEquals(LiveEdit(0, "Hel Three"), LiveEdit.between("Hel", "Hel Three", composing = 3))
        // The keyboard started composing our last word.
        assertEquals(LiveEdit(0, "works for"), LiveEdit.between("Three works", "Three works for", composing = 5))
    }

    /** Applies edits the way an Android text field does. */
    @Test fun anySequenceOfEditsEndsWithTheRightText() {
        val steps = listOf("Three", "Three weeks.", "Three works.", "Three works for me.", "Three works for me, see you", "Three works for me", "")
        for (composing in 0..4) {
            var field = "Old text "
            var ours = ""
            for (next in steps) {
                val c = minOf(composing, ours.length)
                val edit = LiveEdit.between(ours, next, c)
                field = field.dropLast(c).dropLast(edit.delete) + edit.insert
                ours = next
                assertEquals("Old text $next", field)
            }
        }
    }
}
