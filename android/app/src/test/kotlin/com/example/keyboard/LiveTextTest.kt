package com.example.keyboard

import com.example.keyboard.ime.LiveText
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class LiveTextTest {
    private val live = LiveText().apply {
        start(10)
        sent("Three")
        sent("Three works")
    }

    @Test fun ourOwnWordsAreExplainedEvenWhenReportedLate() {
        assertTrue(live.explains(15, 15, 15))
        assertTrue(live.explains(21, 21, 21))
        assertTrue(live.explains(15, 15, -1))
    }

    @Test fun theUserMovingTheCursorIsNot() {
        assertFalse(live.explains(12, 12, 21))
        assertFalse(live.explains(12, 18, 21))
        assertFalse(live.explains(12, 12, -1))
    }

    @Test fun aFieldClearedBySendIsNot() {
        assertFalse(live.explains(0, 0, -1))
        assertFalse(live.explains(10, 10, -1))
    }
}
